import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;

import '../error/exceptions.dart';

typedef TokenProvider = Future<String?> Function();
typedef UnauthorizedHandler = Future<void> Function();

/// Thin HTTP client shared across all feature remote data sources.
///
/// Handles base URL resolution, optional Bearer token injection, JSON decoding,
/// 401 session-expiry notification, and AutoCare's standard error envelope.
class ApiClient {
  ApiClient({
    required http.Client client,
    required String baseUrl,
    this.tokenProvider,
    this.onUnauthorized,
    this.timeout = const Duration(seconds: 10),
  }) : _client = client,
       _baseUri = Uri.parse(baseUrl.endsWith('/') ? baseUrl : '$baseUrl/');

  final http.Client _client;
  final Uri _baseUri;
  final TokenProvider? tokenProvider;
  final UnauthorizedHandler? onUnauthorized;
  final Duration timeout;

  Future<Map<String, dynamic>> getJson(
    String path, {
    Map<String, String>? queryParameters,
    bool authenticated = false,
  }) async {
    final uri = _resolve(path, queryParameters);
    final headers = await _buildHeaders(authenticated: authenticated);
    final response = await _send(() => _client.get(uri, headers: headers));
    return _decodeObject(response, authenticated: authenticated);
  }

  /// GET for endpoints that return a top-level JSON array
  /// (e.g. `/service-categories`, `/neighbourhoods`).
  Future<List<dynamic>> getList(
    String path, {
    Map<String, String>? queryParameters,
    bool authenticated = false,
  }) async {
    final uri = _resolve(path, queryParameters);
    final headers = await _buildHeaders(authenticated: authenticated);
    final response = await _send(() => _client.get(uri, headers: headers));
    final decoded = await _decodeDynamic(
      response,
      authenticated: authenticated,
    );
    if (decoded is List<dynamic>) {
      return decoded;
    }
    throw ApiException(
      statusCode: response.statusCode,
      code: 'invalid_response',
      message:
          'Expected a JSON array response', // l10n-ignore: shown via failureMessage
    );
  }

  Future<dynamic> postJson(
    String path, {
    required Map<String, dynamic> body,
    bool authenticated = false,
  }) async {
    final uri = _resolve(path);
    final headers = await _buildHeaders(
      authenticated: authenticated,
      hasBody: true,
    );
    final response = await _send(
      () => _client.post(uri, headers: headers, body: jsonEncode(body)),
    );
    return _decodeDynamic(response, authenticated: authenticated);
  }

  Future<Map<String, dynamic>> putJson(
    String path, {
    required Map<String, dynamic> body,
    bool authenticated = false,
  }) async {
    final uri = _resolve(path);
    final headers = await _buildHeaders(
      authenticated: authenticated,
      hasBody: true,
    );
    final response = await _send(
      () => _client.put(uri, headers: headers, body: jsonEncode(body)),
    );
    return _decodeObject(response, authenticated: authenticated);
  }

  Future<Map<String, dynamic>> patchJson(
    String path, {
    required Map<String, dynamic> body,
    bool authenticated = false,
  }) async {
    final uri = _resolve(path);
    final headers = await _buildHeaders(
      authenticated: authenticated,
      hasBody: true,
    );
    final response = await _send(
      () => _client.patch(uri, headers: headers, body: jsonEncode(body)),
    );
    return _decodeObject(response, authenticated: authenticated);
  }

  /// POST `multipart/form-data` (text fields plus files) and decode the JSON
  /// object reply. Uploads get a longer [timeout] than JSON calls.
  Future<Map<String, dynamic>> postMultipart(
    String path, {
    Map<String, String> fields = const {},
    List<http.MultipartFile> files = const [],
    bool authenticated = false,
    Duration timeout = const Duration(seconds: 60),
  }) async {
    final request = http.MultipartRequest('POST', _resolve(path))
      ..headers.addAll(await _buildHeaders(authenticated: authenticated))
      ..fields.addAll(fields)
      ..files.addAll(files);
    final response = await _send(
      () async => http.Response.fromStream(await _client.send(request)),
      timeout: timeout,
    );
    return _decodeObject(response, authenticated: authenticated);
  }

  Future<void> delete(String path, {bool authenticated = false}) async {
    final uri = _resolve(path);
    final headers = await _buildHeaders(authenticated: authenticated);
    final response = await _send(() => _client.delete(uri, headers: headers));
    if (response.statusCode < 200 || response.statusCode >= 300) {
      await _notifyIfUnauthorized(response, authenticated: authenticated);
      throw _parseApiError(response);
    }
  }

  Uri _resolve(String path, [Map<String, String>? queryParameters]) {
    final normalizedPath = path.startsWith('/') ? path.substring(1) : path;
    final resolved = _baseUri.resolve(normalizedPath);
    if (queryParameters == null || queryParameters.isEmpty) {
      return resolved;
    }
    return resolved.replace(queryParameters: queryParameters);
  }

  Future<Map<String, String>> _buildHeaders({
    required bool authenticated,
    bool hasBody = false,
  }) async {
    final headers = <String, String>{
      HttpHeaders.acceptHeader: 'application/json',
    };
    if (hasBody) {
      headers[HttpHeaders.contentTypeHeader] =
          'application/json; charset=utf-8';
    }
    if (authenticated && tokenProvider != null) {
      final token = await tokenProvider!();
      if (token != null && token.isNotEmpty) {
        headers[HttpHeaders.authorizationHeader] = 'Bearer $token';
      }
    }
    return headers;
  }

  Future<http.Response> _send(
    Future<http.Response> Function() request, {
    Duration? timeout,
  }) async {
    try {
      return await request().timeout(timeout ?? this.timeout);
    } on SocketException catch (e) {
      throw NetworkException(e.message);
    } on TimeoutException {
      throw const NetworkException('Request timed out'); // l10n-ignore
    } on http.ClientException catch (e) {
      throw NetworkException(e.message);
    }
  }

  Future<Map<String, dynamic>> _decodeObject(
    http.Response response, {
    required bool authenticated,
  }) async {
    final decoded = await _decodeDynamic(
      response,
      authenticated: authenticated,
    );
    if (decoded is Map<String, dynamic>) {
      return decoded;
    }
    throw ApiException(
      statusCode: response.statusCode,
      code: 'invalid_response',
      message: 'Expected a JSON object response', // l10n-ignore
    );
  }

  Future<dynamic> _decodeDynamic(
    http.Response response, {
    required bool authenticated,
  }) async {
    if (response.statusCode < 200 || response.statusCode >= 300) {
      await _notifyIfUnauthorized(response, authenticated: authenticated);
      throw _parseApiError(response);
    }
    if (response.body.isEmpty) {
      return <String, dynamic>{};
    }
    try {
      return jsonDecode(response.body);
    } on FormatException {
      throw ApiException(
        statusCode: response.statusCode,
        code: 'invalid_json',
        message: 'Server returned malformed JSON', // l10n-ignore
      );
    }
  }

  Future<void> _notifyIfUnauthorized(
    http.Response response, {
    required bool authenticated,
  }) async {
    if (authenticated &&
        response.statusCode == HttpStatus.unauthorized &&
        onUnauthorized != null) {
      await onUnauthorized!();
    }
  }

  ApiException _parseApiError(http.Response response) {
    try {
      final decoded = jsonDecode(response.body);
      if (decoded is Map<String, dynamic>) {
        final error = decoded['error'];
        if (error is Map<String, dynamic>) {
          return ApiException(
            statusCode: response.statusCode,
            code: (error['code'] as String?) ?? 'server_error',
            message: (error['message'] as String?) ?? 'Request failed',
            details: error['details'],
          );
        }
      }
    } on FormatException {
      // Fall back to generic status error below.
    }
    return ApiException(
      statusCode: response.statusCode,
      code: 'http_${response.statusCode}',
      // l10n-ignore: shown via failureMessage
      message:
          response.reasonPhrase ?? 'Request failed (${response.statusCode})',
    );
  }
}
