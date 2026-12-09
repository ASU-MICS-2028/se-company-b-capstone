/// Build-time environment configuration passed via `--dart-define`.
class AppEnv {
  const AppEnv._();

  /// Base URL of the FastAPI backend (without trailing slash).
  ///
  /// Defaults to `http://localhost:8000` (iOS simulator / desktop).
  /// Pass `--dart-define=API_BASE_URL=http://10.0.2.2:8000` on Android emulator,
  /// or `--dart-define=API_BASE_URL=https://autocare.mesorablocks.online` for staging.
  static const String apiBaseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'http://localhost:8000',
  );
}
