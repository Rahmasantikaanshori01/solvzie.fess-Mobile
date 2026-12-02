/// Application-level configuration constants.
///
/// Pass `--dart-define=FACEBOOK_APP_ID=<your_app_id>` at build/run time, or
/// replace the default value in this local config file when deploying.
class AppConfig {
  const AppConfig._();

  /// Meta/Facebook App ID required by Instagram Stories (`source_application`).
  static const String facebookAppId = String.fromEnvironment(
    'FACEBOOK_APP_ID',
    defaultValue: 'YOUR_FACEBOOK_APP_ID',
  );
}
