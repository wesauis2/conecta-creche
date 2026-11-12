// Worker Spark: poll notifications com fcmStatus=pending e envia FCM HTTP v1.
//
// Uso:
//   dart run tool/fcm_push_worker.dart
//   dart run tool/fcm_push_worker.dart --once
//   dart run tool/fcm_push_worker.dart --once --dry-run
//   dart run tool/fcm_push_worker.dart --interval 10
//
// Credenciais:
//   FIREBASE_PROJECT_ID=...
//   GOOGLE_APPLICATION_CREDENTIALS=/path/sa.json
//   ou GOOGLE_OAUTH_ACCESS_TOKEN / gcloud ADC
//   FIRESTORE_EMULATOR_HOST=host:porta (lab)

import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:conecta_creche/fcm/fcm_delivery_status.dart';

import 'lib/fcm_http_v1.dart';
import 'lib/google_access_token.dart';

/// Espelha [NotificationRepository.broadcastUserId] sem importar Flutter.
const _broadcastUserId = '__broadcast__';

Future<void> main(List<String> args) async {
  final parsed = _parseArgs(args);
  if (parsed.showHelp) {
    _printUsage();
    exit(0);
  }

  final client = await WorkerFirestoreClient.connect();
  if (!client.isEmulator &&
      (client.accessToken == null || client.accessToken!.isEmpty)) {
    stderr.writeln(
      'Sem access token Admin/ADC. Defina GOOGLE_APPLICATION_CREDENTIALS, '
      'GOOGLE_OAUTH_ACCESS_TOKEN ou faça gcloud auth application-default login.',
    );
    client.close();
    exit(1);
  }

  stdout.writeln(
    'FCM worker · project=${client.projectId} '
    'interval=${parsed.intervalSeconds}s '
    '${parsed.once ? '(once)' : '(loop)'}'
    '${parsed.dryRun ? ' dry-run' : ''}',
  );

  try {
    if (parsed.once) {
      final n = await _drainOnce(client, dryRun: parsed.dryRun);
      stdout.writeln('Rodada concluída: $n doc(s) processado(s).');
    } else {
      while (true) {
        final n = await _drainOnce(client, dryRun: parsed.dryRun);
        if (n > 0) {
          stdout.writeln('Rodada: $n doc(s) processado(s).');
        }
        await Future<void>.delayed(
          Duration(seconds: parsed.intervalSeconds),
        );
      }
    }
  } finally {
    client.close();
  }
}

class _Args {
  const _Args({
    required this.once,
    required this.dryRun,
    required this.intervalSeconds,
    required this.showHelp,
  });

  final bool once;
  final bool dryRun;
  final int intervalSeconds;
  final bool showHelp;
}

_Args _parseArgs(List<String> args) {
  var once = false;
  var dryRun = false;
  var intervalSeconds = 5;
  var showHelp = false;

  for (var i = 0; i < args.length; i++) {
    final arg = args[i];
    switch (arg) {
      case '--once':
        once = true;
      case '--dry-run':
        dryRun = true;
      case '--interval':
        if (i + 1 >= args.length) {
          stderr.writeln('Falta valor para --interval');
          exit(64);
        }
        intervalSeconds = int.tryParse(args[++i]) ?? 5;
        if (intervalSeconds < 1) intervalSeconds = 1;
      case '--help':
      case '-h':
        showHelp = true;
      default:
        stderr.writeln('Argumento desconhecido: $arg');
        _printUsage();
        exit(64);
    }
  }

  return _Args(
    once: once,
    dryRun: dryRun,
    intervalSeconds: intervalSeconds,
    showHelp: showHelp,
  );
}

void _printUsage() {
  stdout.writeln('''
Uso: dart run tool/fcm_push_worker.dart [opções]

  (sem args)     Loop contínuo (poll a cada --interval segundos)
  --once         Uma rodada e sai
  --dry-run      Lista pendentes sem enviar nem atualizar
  --interval N   Segundos entre polls no loop (default: 5)
  -h, --help     Esta ajuda

Credenciais/projeto:
  FIREBASE_PROJECT_ID=...
  GOOGLE_APPLICATION_CREDENTIALS=...  ou ADC / GOOGLE_OAUTH_ACCESS_TOKEN
  FIRESTORE_EMULATOR_HOST=host:porta
''');
}

Future<int> _drainOnce(
  WorkerFirestoreClient client, {
  required bool dryRun,
}) async {
  final pending = await client.listPendingNotifications();
  if (pending.isEmpty) {
    return 0;
  }

  var processed = 0;
  for (final doc in pending) {
    processed++;
    stdout.writeln(
      'pending ${doc.id} userId=${doc.userId ?? '(broadcast)'} '
      '"${doc.title}"',
    );
    if (dryRun) {
      continue;
    }

    final tokens = doc.userId == null || doc.userId == _broadcastUserId
        ? await client.listAllTokens()
        : await client.listTokensForUid(doc.userId!);

    if (tokens.isEmpty) {
      await client.markDelivery(
        doc.id,
        status: FcmDeliveryStatus.skipped,
        error: 'no device tokens',
      );
      stdout.writeln('  -> skipped (sem tokens)');
      continue;
    }

    final accessToken = client.accessToken;
    if (accessToken == null || accessToken.isEmpty) {
      await client.markDelivery(
        doc.id,
        status: FcmDeliveryStatus.failed,
        error: 'no access token for FCM',
      );
      stdout.writeln('  -> failed (sem token OAuth para FCM)');
      continue;
    }

    var successes = 0;
    String? lastError;
    for (final token in tokens) {
      final ok = await sendFcmHttpV1(
        projectId: client.projectId,
        accessToken: accessToken,
        token: token,
        title: doc.title,
        body: doc.body,
        data: {
          'notificationId': doc.id,
          'title': doc.title,
          'body': doc.body,
          if (doc.sourceType != null) 'sourceType': doc.sourceType!,
          if (doc.sourceId != null) 'sourceId': doc.sourceId!,
        },
      );
      if (ok) {
        successes++;
      } else {
        lastError = 'fcm send rejected';
      }
    }

    final status = resolveDeliveryStatus(
      tokenCount: tokens.length,
      successCount: successes,
    );
    await client.markDelivery(
      doc.id,
      status: status,
      error: status == FcmDeliveryStatus.failed ? lastError : null,
    );
    stdout.writeln(
      '  -> ${status.firestoreValue} ($successes/${tokens.length})',
    );
  }
  return processed;
}

class PendingNotification {
  const PendingNotification({
    required this.id,
    required this.title,
    required this.body,
    this.userId,
    this.sourceType,
    this.sourceId,
  });

  final String id;
  final String title;
  final String body;
  final String? userId;
  final String? sourceType;
  final String? sourceId;
}

class WorkerFirestoreClient {
  WorkerFirestoreClient._({
    required this.baseUrl,
    required this.projectId,
    required HttpClient http,
    required this.isEmulator,
    this.accessToken,
  }) : _http = http;

  final String baseUrl;
  final String projectId;
  final String? accessToken;
  final bool isEmulator;
  final HttpClient _http;

  static Future<WorkerFirestoreClient> connect() async {
    final env = Platform.environment;
    final projectId = env['FIREBASE_PROJECT_ID'] ??
        env['GCLOUD_PROJECT'] ??
        env['GOOGLE_CLOUD_PROJECT'];
    final emulator = env['FIRESTORE_EMULATOR_HOST'];

    if (emulator != null && emulator.isNotEmpty) {
      final resolved = (projectId == null || projectId.isEmpty)
          ? 'conecta-creche-emulator'
          : projectId;
      final base =
          'http://$emulator/v1/projects/$resolved/databases/(default)/documents';
      stdout.writeln('Usando emulador Firestore em $emulator ($resolved)');
      return WorkerFirestoreClient._(
        baseUrl: base,
        projectId: resolved,
        http: HttpClient(),
        isEmulator: true,
        accessToken: await resolveGoogleAccessToken(),
      );
    }

    if (projectId == null || projectId.isEmpty) {
      stderr.writeln(
        'Defina FIREBASE_PROJECT_ID (e credenciais) ou '
        'FIRESTORE_EMULATOR_HOST.',
      );
      exit(1);
    }

    final token = await resolveGoogleAccessToken();
    final base =
        'https://firestore.googleapis.com/v1/projects/$projectId/databases/(default)/documents';
    return WorkerFirestoreClient._(
      baseUrl: base,
      projectId: projectId,
      http: HttpClient(),
      isEmulator: false,
      accessToken: token,
    );
  }

  void close() => _http.close(force: true);

  Future<List<PendingNotification>> listPendingNotifications() async {
    // Structured query: fcmStatus == pending
    final uri = Uri.parse(
      baseUrl.replaceFirst('/documents', '/documents:runQuery'),
    );
    final body = {
      'structuredQuery': {
        'from': [
          {'collectionId': 'notifications'},
        ],
        'where': {
          'fieldFilter': {
            'field': {'fieldPath': 'fcmStatus'},
            'op': 'EQUAL',
            'value': {'stringValue': FcmDeliveryStatus.pending.firestoreValue},
          },
        },
        'limit': 50,
      },
    };

    final json = await _request('POST', uri, body: body);
    // runQuery returns a JSON array of {document?, readTime?}
    final rows = json['__array__'] as List<dynamic>? ?? const [];
    final out = <PendingNotification>[];
    for (final raw in rows) {
      if (raw is! Map<String, dynamic>) continue;
      final doc = raw['document'] as Map<String, dynamic>?;
      if (doc == null) continue;
      final name = doc['name'] as String? ?? '';
      final id = name.split('/').last;
      final fields = doc['fields'] as Map<String, dynamic>? ?? {};
      out.add(
        PendingNotification(
          id: id,
          title: _stringField(fields['title']) ?? '',
          body: _stringField(fields['body']) ?? '',
          userId: _stringField(fields['userId']),
          sourceType: _stringField(fields['sourceType']),
          sourceId: _stringField(fields['sourceId']),
        ),
      );
    }
    return out;
  }

  Future<List<String>> listTokensForUid(String uid) async {
    final all = await _listTokenDocs();
    return [
      for (final t in all)
        if (t.uid == uid && t.token.isNotEmpty) t.token,
    ];
  }

  Future<List<String>> listAllTokens() async {
    final all = await _listTokenDocs();
    return [
      for (final t in all)
        if (t.token.isNotEmpty) t.token,
    ];
  }

  Future<List<({String uid, String token})>> _listTokenDocs() async {
    final tokens = <({String uid, String token})>[];
    String? pageToken;
    do {
      final uri = Uri.parse(
        '$baseUrl/fcm_tokens${pageToken == null ? '' : '?pageToken=${Uri.encodeQueryComponent(pageToken)}'}',
      );
      final json = await _request('GET', uri);
      final docs = json['documents'] as List<dynamic>? ?? const [];
      for (final raw in docs) {
        if (raw is! Map<String, dynamic>) continue;
        final fields = raw['fields'] as Map<String, dynamic>? ?? {};
        final uid = _stringField(fields['uid']);
        final token = _stringField(fields['token']);
        if (uid != null && token != null) {
          tokens.add((uid: uid, token: token));
        }
      }
      pageToken = json['nextPageToken'] as String?;
    } while (pageToken != null && pageToken.isNotEmpty);
    return tokens;
  }

  Future<void> markDelivery(
    String id, {
    required FcmDeliveryStatus status,
    String? error,
  }) async {
    final now = DateTime.now().toUtc().toIso8601String();
    final fields = <String, dynamic>{
      'fcmStatus': {'stringValue': status.firestoreValue},
      'fcmAttemptedAt': {'timestampValue': now},
    };
    if (error != null && error.isNotEmpty) {
      fields['fcmError'] = {'stringValue': error};
    } else {
      fields['fcmError'] = {'nullValue': null};
    }

    final mask = [
      'fcmStatus',
      'fcmAttemptedAt',
      'fcmError',
    ].map(Uri.encodeQueryComponent).join('&updateMask.fieldPaths=');
    final uri = Uri.parse(
      '$baseUrl/notifications/$id?updateMask.fieldPaths=$mask',
    );
    await _request('PATCH', uri, body: {'fields': fields});
  }

  Future<Map<String, dynamic>> _request(
    String method,
    Uri uri, {
    Map<String, dynamic>? body,
  }) async {
    final request = await _http.openUrl(method, uri);
    request.headers.set(HttpHeaders.contentTypeHeader, 'application/json');
    if (accessToken != null && accessToken!.isNotEmpty) {
      request.headers.set(
        HttpHeaders.authorizationHeader,
        'Bearer $accessToken',
      );
    }
    if (body != null) {
      request.add(utf8.encode(jsonEncode(body)));
    }
    final response = await request.close();
    final payload = await response.transform(utf8.decoder).join();
    if (response.statusCode < 200 || response.statusCode >= 300) {
      stderr.writeln('Firestore REST $method $uri -> ${response.statusCode}');
      stderr.writeln(payload);
      throw StateError('Firestore REST ${response.statusCode}');
    }
    if (payload.isEmpty) return {};
    final decoded = jsonDecode(payload);
    // runQuery returns a top-level JSON array.
    if (decoded is List) {
      return {'__array__': decoded};
    }
    return decoded as Map<String, dynamic>;
  }
}

String? _stringField(Object? field) {
  if (field is Map<String, dynamic>) {
    return field['stringValue'] as String?;
  }
  return null;
}
