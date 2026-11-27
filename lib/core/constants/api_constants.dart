/// football-data.org v4 configuration.
///
/// The API key is injected at build time and is never hardcoded:
///   flutter run --dart-define=FOOTBALL_API_KEY=your_key_here
class ApiConstants {
  const ApiConstants._();

  static const String baseUrl = 'https://api.football-data.org/v4';

  /// GET /matches?dateFrom=YYYY-MM-DD&dateTo=YYYY-MM-DD
  /// (free tier: max 10-day range per request).
  static const String matchesEndpoint = '/matches';

  /// Header football-data.org uses for authentication.
  static const String authHeader = 'X-Auth-Token';

  /// Reads the build-time variable NAMED `FOOTBALL_API_KEY`.
  /// The value lives in the gitignored `dart_defines.json`, never in source.
  static const String apiKey = String.fromEnvironment('FOOTBALL_API_KEY');

  static bool get hasApiKey => apiKey.isNotEmpty;

  static const Duration connectTimeout = Duration(seconds: 10);
  static const Duration receiveTimeout = Duration(seconds: 15);
}
