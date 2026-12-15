import 'dart:convert';

/// The `role` claim of an AutoCare access token, or null if it can't be read.
///
/// The backend's token is `<payload>.<signature>`, where the payload is
/// unpadded URL-safe base64 of `{"sub", "role", "exp"}`. The app reads the role
/// only to choose which screens to show after log-in; the server still checks
/// the role and the signature on every request, so a tampered token gets
/// nothing it couldn't already get.
String? roleFromToken(String token) {
  final dot = token.indexOf('.');
  final payload = dot < 0 ? token : token.substring(0, dot);
  if (payload.isEmpty) return null;
  try {
    final normalized = base64Url.normalize(payload);
    final decoded = jsonDecode(utf8.decode(base64Url.decode(normalized)));
    if (decoded is Map && decoded['role'] is String) {
      return decoded['role'] as String;
    }
  } on FormatException {
    return null;
  }
  return null;
}
