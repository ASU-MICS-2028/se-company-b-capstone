/// Exception thrown by remote data sources when the backend returns a non-2xx
/// response matching AutoCare's standard error envelope:
/// `{"error": {"code": "...", "message": "...", "details": ...}}`.
class ApiException implements Exception {
  const ApiException({
    required this.statusCode,
    required this.code,
    required this.message,
    this.details,
  });

  final int statusCode;
  final String code;
  final String message;
  final Object? details;

  @override
  String toString() => 'ApiException($statusCode, $code): $message';
}

/// Exception thrown when a request cannot reach the server (offline, DNS, timeout).
class NetworkException implements Exception {
  const NetworkException([
    this.message = 'Unable to reach the server',
  ]); // l10n-ignore: shown via failureMessage

  final String message;

  @override
  String toString() => 'NetworkException: $message';
}
