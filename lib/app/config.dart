/// Build-time settings, passed with `--dart-define`.
///
///   flutter run                                                      # built-in content, works offline
///   flutter run --dart-define=DEMO_CONTENT=false \
///               --dart-define=API_URL=https://api.example.com/api/v1  # content from english-fluency-backend
class AppConfig {
  static const appName = 'Bolo';
  static const bnName = 'বলো';

  /// english-fluency-backend base URL, including `/api/v1`. On the Android emulator, the host
  /// machine is 10.0.2.2, so the default points there.
  static const apiUrl = String.fromEnvironment('API_URL', defaultValue: 'http://10.0.2.2:4000/api/v1');

  /// True: read the content bundled in `assets/content` (exported from the web app).
  /// False: read `/life/*` from the backend.
  static const demoContent = bool.fromEnvironment('DEMO_CONTENT', defaultValue: true);
}
