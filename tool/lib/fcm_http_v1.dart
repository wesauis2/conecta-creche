import 'dart:convert';
import 'dart:io';

/// Envio FCM HTTP v1. Retorna false em qualquer falha (não lança).
Future<bool> sendFcmHttpV1({
  required String projectId,
  required String accessToken,
  required String token,
  required String title,
  required String body,
  Map<String, String> data = const {},
  HttpClient? httpClient,
}) async {
  final uri = Uri.parse(
    'https://fcm.googleapis.com/v1/projects/$projectId/messages:send',
  );
  final payload = {
    'message': {
      'token': token,
      'notification': {'title': title, 'body': body},
      if (data.isNotEmpty) 'data': data,
      'android': {
        'priority': 'HIGH',
        'notification': {
          'channel_id': 'conecta_creche_default',
        },
      },
    },
  };

  final client = httpClient ?? HttpClient();
  final ownsClient = httpClient == null;
  try {
    final req = await client.postUrl(uri);
    req.headers.set(HttpHeaders.authorizationHeader, 'Bearer $accessToken');
    req.headers.contentType = ContentType.json;
    req.add(utf8.encode(jsonEncode(payload)));
    final res = await req.close();
    final text = await res.transform(utf8.decoder).join();
    if (res.statusCode >= 200 && res.statusCode < 300) {
      return true;
    }
    stderr.writeln('FCM HTTP ${res.statusCode}: $text');
    return false;
  } on Object catch (error) {
    stderr.writeln('FCM erro: $error');
    return false;
  } finally {
    if (ownsClient) {
      client.close(force: true);
    }
  }
}
