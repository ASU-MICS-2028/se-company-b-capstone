import 'dart:convert';

/// A token shaped like the backend's (`<payload>.<signature>`), for [role].
String tokenFor(String role) {
  final payload = base64Url
      .encode(utf8.encode(jsonEncode({'sub': 7, 'role': role, 'exp': 0})))
      .replaceAll('=', '');
  return '$payload.signature';
}
