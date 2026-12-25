import 'package:firebase_app_check/firebase_app_check.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';

import 'firebase_env_config.dart';

/// Initializes Firebase Web (Auth, Firestore, and optional App Check) from
/// compile-time `--dart-define` values without committing secrets to Git.
class FirebaseBootstrap {
  const FirebaseBootstrap._();

  static bool _isReady = false;
  static String? _initError;

  /// True when Firebase was initialized with live credentials.
  static bool get isReady => _isReady;

  /// Non-null if Firebase initialization failed despite credentials being supplied.
  static String? get initError => _initError;

  static Future<void> initialize() async {
    if (_isReady) return;
    if (!FirebaseEnvConfig.hasLiveWebConfig) {
      return;
    }

    try {
      await Firebase.initializeApp(
        options: FirebaseOptions(
          apiKey: FirebaseEnvConfig.apiKey,
          authDomain: FirebaseEnvConfig.authDomain,
          projectId: FirebaseEnvConfig.projectId,
          appId: FirebaseEnvConfig.appId.isNotEmpty
              ? FirebaseEnvConfig.appId
              : '1:000000000000:web:privacly',
          messagingSenderId: FirebaseEnvConfig.messagingSenderId,
        ),
      );

      if (kIsWeb && FirebaseEnvConfig.appCheckSiteKey.trim().isNotEmpty) {
        try {
          await FirebaseAppCheck.instance.activate(
            webProvider: ReCaptchaV3Provider(FirebaseEnvConfig.appCheckSiteKey.trim()),
          );
        } catch (_) {
          // App Check activation failure should not block core app startup.
        }
      }

      _isReady = true;
      _initError = null;
    } catch (e) {
      _isReady = false;
      _initError = 'Firebase initialization failed: $e';
    }
  }
}
