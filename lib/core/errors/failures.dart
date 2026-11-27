/// Domain-level failures surfaced to the presentation layer.
///
/// The repository converts low-level exceptions (Dio, parsing) into one of
/// these so the UI never has to know about networking details.
sealed class Failure implements Exception {
  const Failure(this.message);

  final String message;

  @override
  String toString() => '$runtimeType: $message';
}

/// No connection, DNS failure, timeout, etc.
class NetworkFailure extends Failure {
  const NetworkFailure([super.message = 'Check your internet connection.']);
}

/// 400/403 from the API: missing or invalid key, or a competition outside
/// the free tier.
class UnauthorizedFailure extends Failure {
  const UnauthorizedFailure([
    super.message = 'API key missing or not allowed to access this data.',
  ]);
}

/// 429: free tier allows 10 requests per minute.
class RateLimitFailure extends Failure {
  const RateLimitFailure([
    super.message = 'Too many requests. Please wait a minute and try again.',
  ]);
}

/// Any other non-2xx response.
class ServerFailure extends Failure {
  const ServerFailure(super.message, {this.statusCode});

  final int? statusCode;
}

/// The response arrived but did not match the expected JSON shape.
class ParsingFailure extends Failure {
  const ParsingFailure([super.message = 'Unexpected data from the server.']);
}
