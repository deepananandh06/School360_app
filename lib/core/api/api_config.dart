class ApiConfig {
  /// 10.0.2.2 is the Android emulator's alias for the host machine's
  /// localhost, where the Spring Boot backend runs in local dev.
  /// Override for a real device or deployed backend:
  ///   flutter run --dart-define=API_BASE_URL=https://your-backend-host
  static const String baseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'http://10.0.2.2:8080',
  );
}
