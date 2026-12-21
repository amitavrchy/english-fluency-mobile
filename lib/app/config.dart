class AppConfig {
  static const appName = 'Bolo';
  static const bnName = 'বলো';

  /// Backend base URL, including `/api/v1`. Override with `--dart-define`.
  static const apiUrl = String.fromEnvironment('API_URL', defaultValue: 'https://13.60.42.245.sslip.io/api/v1');

  /// True: read the content bundled in `assets/content` (exported from the web app).
  /// False: read `/life/*` from the backend.
  static const demoContent = bool.fromEnvironment('DEMO_CONTENT', defaultValue: false);
}
