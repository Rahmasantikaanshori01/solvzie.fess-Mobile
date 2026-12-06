import 'dart:io';

import 'package:flutter/foundation.dart';

/// Application-level configuration constants.
///
/// Pass `--dart-define=API_BASE_URL=http://<ip>:8000` when testing on a real device,
/// and `--dart-define=FACEBOOK_APP_ID=<your_app_id>` when deploying Instagram Story share.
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
    if (!kIsWeb && Platform.isAndroid) {
      return 'http://127.0.0.1:8000';
    }
    return 'http://127.0.0.1:8000';
  }

  /// Meta/Facebook App ID required by Instagram Stories (`source_application`).
  static const String facebookAppId = String.fromEnvironment(
    'FACEBOOK_APP_ID',
    defaultValue: 'YOUR_FACEBOOK_APP_ID',
  );
}