import 'package:flutter/foundation.dart';

/// Application-level configuration constants.
///
/// Untuk perangkat fisik, jalankan:
/// flutter run --dart-define=API_BASE_URL=http://<IP-LAPTOP>:8000
class AppConfig {
  const AppConfig._();

  static const String _envApiBaseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: '',
  );

  /// Base URL of the unified Laravel backend API.
  static String get apiBaseUrl {
    if (_envApiBaseUrl.trim().isNotEmpty) {
      return _envApiBaseUrl.trim().replaceAll(RegExp(r'/+$'), '');
    }

    // Default lokal untuk pengembangan di desktop/web.
    return 'http://127.0.0.1:8000';
  }

  static const String facebookAppId = String.fromEnvironment(
    'FACEBOOK_APP_ID',
    defaultValue: 'YOUR_FACEBOOK_APP_ID',
  );
}