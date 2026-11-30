import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;

import '../error/exceptions.dart';

typedef TokenProvider = Future<String?> Function();

/// Thin HTTP client shared across all feature remote data sources.
///
/// Handles base URL resolution, optional Bearer token injection, JSON decoding,
/// and AutoCare's standard `{"error": {"code", "message", "details"}}` envelope.
class ApiClient {
  ApiClient({
    required http.Client client,
    required String baseUrl,
    this.tokenProvider,
    this.timeout = const Duration(seconds: 10),
  }) : _client = client,
       _baseUri = Uri.parse(baseUrl.endsWith('/') ? baseUrl : '$baseUrl/');

  final http.Client _client;
  final Uri _baseUri;
  final TokenProvider? tokenProvider;
  final Duration timeout;

  Future<Map<String, dynamic>> getJson(
    String path, {
    Map<String, String>? queryParameters,
    bool authenticated = false,
  }) async {
    final uri = _resolve(path, queryParameters);
    final headers = await _buildHeaders(authenticated: authenticated);
    final response = await _send(() => _client.get(uri, headers: headers));
    return _decodeObject(response);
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
    return _decodeDynamic(response);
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
    return _decodeObject(response);
  }

  Future<void> delete(String path, {bool authenticated = false}) async {
    final uri = _resolve(path);
    final headers = await _buildHeaders(authenticated: authenticated);
    final response = await _send(() => _client.delete(uri, headers: headers));
    if (response.statusCode < 200 || response.statusCode >= 300) {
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
    final headers = <String, String>{HttpHeaders.acceptHeader: 'application/json'};
    if (hasBody) {
      headers[HttpHeaders.contentTypeHeader] = 'application/json; charset=utf-8';
    }
    if (authenticated && tokenProvider != null) {
      final token = await tokenProvider!();
      if (token != null && token.isNotEmpty) {
        headers[HttpHeaders.authorizationHeader] = 'Bearer $token';
      }
    }
    return headers;
  }

  Future<http.Response> _send(Future<http.Response> Function() request) async {
    try {
      return await request().timeout(timeout);
    } on SocketException catch (e) {
      throw NetworkException(e.message);
    } on TimeoutException {
      throw const NetworkException('Request timed out');
    } on http.ClientException catch (e) {
      throw NetworkException(e.message);
    }
  }

  Map<String, dynamic> _decodeObject(http.Response response) {
    final decoded = _decodeDynamic(response);
    if (decoded is Map<String, dynamic>) {
      return decoded;
    }
    throw ApiException(
      statusCode: response.statusCode,
      code: 'invalid_response',
      message: 'Expected a JSON object response',
    );
  }

  dynamic _decodeDynamic(http.Response response) {
    if (response.statusCode < 200 || response.statusCode >= 300) {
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
        message: 'Server returned malformed JSON',
      );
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
      message: response.reasonPhrase ?? 'Request failed (${response.statusCode})',
    );
  }
}
