import 'dart:convert';

import 'package:flutter/foundation.dart' show debugPrint;
import 'package:flutter/services.dart' show rootBundle;

/// Configuration for the third-party services used by the app.
///
/// All values live in the gitignored `secrets.json` file at the repository
/// root. It is bundled as a Flutter asset so a normal `flutter run` or
/// `flutter build apk` works without passing any extra flags.
///
/// Copy `secrets.example.json` to `secrets.json` and fill it in. If the file is
/// missing, GIF search and media uploads fail closed with a clear message, and
/// Firebase is left uninitialized instead of sending empty credentials.
///
/// The file is bundled into the app and can be extracted, so treat these as
/// client identifiers rather than true server secrets. Keep real server
/// secrets (Cloudinary API secret, moderation keys) in Cloud Functions.
abstract final class AppEnv {
  static const String _assetPath = 'secrets.json';

  static Map<String, dynamic> _config = const <String, dynamic>{};
  static bool _loaded = false;

  static String get giphyApiKey => _read('GIPHY_API_KEY');
  static String get cloudinaryCloudName => _read('CLOUDINARY_CLOUD_NAME');
  static String get cloudinaryUploadPreset => _read('CLOUDINARY_UPLOAD_PRESET');

  static bool get hasGiphy => giphyApiKey.isNotEmpty;

  static bool get hasCloudinary =>
      cloudinaryCloudName.isNotEmpty && cloudinaryUploadPreset.isNotEmpty;

  /// The `FIREBASE` object from `secrets.json`, or null if it is missing.
  static Map<String, dynamic>? get firebaseConfig {
    final value = _config['FIREBASE'];
    return value is Map<String, dynamic> ? value : null;
  }

  static bool get hasFirebase => firebaseConfig != null;

  /// Loads the local configuration. Safe to call more than once.
  static Future<void> load() async {
    if (_loaded) return;
    _loaded = true;

    try {
      final raw = await rootBundle.loadString(_assetPath);
      final decoded = jsonDecode(raw);
      if (decoded is Map<String, dynamic>) {
        _config = decoded;
      } else {
        debugPrint('AppEnv: $_assetPath must contain a JSON object.');
      }
    } catch (e) {
      // Missing or malformed local file: leave the affected features
      // disabled and let the UI explain what is not configured.
      debugPrint('AppEnv: could not load $_assetPath: $e');
    }
  }

  static String _read(String key) {
    final value = _config[key];
    return value is String ? value.trim() : '';
  }
}
