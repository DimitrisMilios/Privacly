/// Compile-time environment configuration for Firebase Web & Cloud Firestore.
///
/// SECURITY:
/// No secrets are hardcoded in the public repository. Values are injected via
/// `--dart-define=FIREBASE_API_KEY=...` (or GitHub Actions Secrets during CI/CD).
class FirebaseEnvConfig {
  const FirebaseEnvConfig._();

  static const String apiKey = String.fromEnvironment('FIREBASE_API_KEY');
  static const String authDomain = String.fromEnvironment(
    'FIREBASE_AUTH_DOMAIN',
    defaultValue: 'privacly.firebaseapp.com',
  );
  static const String projectId = String.fromEnvironment(
    'FIREBASE_PROJECT_ID',
    defaultValue: 'privacly',
  );
  static const String appId = String.fromEnvironment('FIREBASE_APP_ID');
  static const String messagingSenderId = String.fromEnvironment('FIREBASE_MESSAGING_SENDER_ID');
  static const String appCheckSiteKey = String.fromEnvironment('FIREBASE_APP_CHECK_SITE_KEY');

  /// True when a live Firebase Web API key has been provided via `--dart-define`.
  static bool get hasLiveWebConfig => apiKey.trim().isNotEmpty && projectId.trim().isNotEmpty;
}
