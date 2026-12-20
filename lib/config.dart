class AppConfig {
  static const String apiBaseUrl = String.fromEnvironment(
    'YAARA_API_BASE_URL',
    defaultValue: 'http://localhost:3000',
  );

  static Uri get chatEndpoint => Uri.parse('$apiBaseUrl/api/chat');
}
