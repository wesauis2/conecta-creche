import 'dart:io';

/// Resolve an OAuth access token for Firestore REST + FCM HTTP v1.
///
/// Order: GOOGLE_OAUTH_ACCESS_TOKEN / FIREBASE_ACCESS_TOKEN -> gcloud ADC ->
/// gcloud user token. Returns null when none is available.
Future<String?> resolveGoogleAccessToken() async {
  for (final key in const [
    'GOOGLE_OAUTH_ACCESS_TOKEN',
    'FIREBASE_ACCESS_TOKEN',
  ]) {
    final fromEnv = Platform.environment[key];
    if (fromEnv != null && fromEnv.trim().isNotEmpty) {
      return fromEnv.trim();
    }
  }

  final adc = await _runCapture('gcloud', [
    'auth',
    'application-default',
    'print-access-token',
  ]);
  if (adc != null && adc.trim().isNotEmpty) {
    return adc.trim();
  }

  final user = await _runCapture('gcloud', ['auth', 'print-access-token']);
  if (user != null && user.trim().isNotEmpty) {
    return user.trim();
  }

  return null;
}

Future<String?> _runCapture(String executable, List<String> args) async {
  try {
    final result = await Process.run(executable, args, runInShell: false);
    if (result.exitCode != 0) return null;
    return result.stdout.toString();
  } catch (_) {
    return null;
  }
}
