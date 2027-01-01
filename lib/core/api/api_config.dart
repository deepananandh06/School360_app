class ApiConfig {
  /// Defaults to the dev backend the web app uses (VITE_API_BASE_URL).
  /// For a backend on this machine, seen from the Android emulator:
  ///   flutter run --dart-define=API_BASE_URL=http://10.0.2.2:8080
  static const String baseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'https://render-ryx9.onrender.com',
  );
}
