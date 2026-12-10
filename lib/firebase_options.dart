// Firebase configuration loaded from the gitignored root `secrets.json` file.
// Do not hard-code credentials here. Copy `secrets.example.json` to
// `secrets.json` and fill in the FIREBASE object.
import 'package:firebase_core/firebase_core.dart' show FirebaseOptions;
import 'package:flutter/foundation.dart'
    show defaultTargetPlatform, kIsWeb, TargetPlatform;

import 'app/env.dart';

/// Default [FirebaseOptions] for use with this app.
///
/// Values are read from [AppEnv], which is populated from `secrets.json` during
/// start-up in `main()`.
class DefaultFirebaseOptions {
  static FirebaseOptions get currentPlatform {
    if (kIsWeb) {
      return web;
    }
    switch (defaultTargetPlatform) {
      case TargetPlatform.android:
        return android;
      case TargetPlatform.iOS:
        return ios;
      case TargetPlatform.macOS:
        return macos;
      case TargetPlatform.windows:
        return windows;
      case TargetPlatform.linux:
        throw UnsupportedError(
          'DefaultFirebaseOptions have not been configured for linux - '
          'you can reconfigure this by running the FlutterFire CLI again.',
        );
      default:
        throw UnsupportedError(
          'DefaultFirebaseOptions are not supported for this platform.',
        );
    }
  }

  static FirebaseOptions get web => _options('WEB', web: true);

  static FirebaseOptions get android => _options('ANDROID');

  static FirebaseOptions get ios => _options('IOS');

  static FirebaseOptions get macos => _options('MACOS');

  static FirebaseOptions get windows => _options('WINDOWS', web: true);

  static FirebaseOptions _options(String platformKey, {bool web = false}) {
    final firebase = AppEnv.firebaseConfig;
    if (firebase == null) {
      throw UnsupportedError(
        'Firebase is not configured. Add a FIREBASE object to secrets.json '
        '(see secrets.example.json).',
      );
    }

    final platform = firebase[platformKey];
    if (platform is! Map<String, dynamic>) {
      throw UnsupportedError(
        'Firebase is not configured for $platformKey. Add '
        'FIREBASE.$platformKey to secrets.json.',
      );
    }

    String required(Map<String, dynamic> values, String key, String path) {
      final value = values[key];
      if (value is! String || value.trim().isEmpty) {
        throw UnsupportedError(
          'Firebase is missing $path in secrets.json.',
        );
      }
      return value.trim();
    }

    String? optional(Map<String, dynamic> values, String key) {
      final value = values[key];
      return value is String && value.trim().isNotEmpty ? value.trim() : null;
    }

    return FirebaseOptions(
      apiKey: required(platform, 'API_KEY', 'FIREBASE.$platformKey.API_KEY'),
      appId: required(platform, 'APP_ID', 'FIREBASE.$platformKey.APP_ID'),
      messagingSenderId: required(
        firebase,
        'MESSAGING_SENDER_ID',
        'FIREBASE.MESSAGING_SENDER_ID',
      ),
      projectId: required(firebase, 'PROJECT_ID', 'FIREBASE.PROJECT_ID'),
      storageBucket: optional(firebase, 'STORAGE_BUCKET'),
      authDomain: web ? optional(platform, 'AUTH_DOMAIN') : null,
      measurementId: web ? optional(platform, 'MEASUREMENT_ID') : null,
      iosBundleId: optional(platform, 'BUNDLE_ID'),
    );
  }
}
