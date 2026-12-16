import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;

import '../error/exceptions.dart';
import '../storage/refresh_token_store.dart';
import 'session_cubit.dart';

/// Swaps the stored refresh token for a new pair when an authenticated call gets 401, so
/// leaving the app for more than 12 hours doesn't sign the user out.
///
/// Calls `/auth/refresh` with its own client, not [ApiClient], so a refresh can't trigger
/// another refresh. Only one refresh runs at a time: concurrent 401s share it, because a
/// refresh token works once and reusing it signs the device out.
class SessionRefresher {
  SessionRefresher({
    required http.Client client,
    required String baseUrl,
    required RefreshTokenStore store,
    required SessionCubit Function() session,
    this.timeout = const Duration(seconds: 10),
  }) : _client = client,
       _base = Uri.parse(baseUrl.endsWith('/') ? baseUrl : '$baseUrl/'),
       _store = store,
       _session = session;

  final http.Client _client;
  final Uri _base;
  final RefreshTokenStore _store;
  final SessionCubit Function() _session;
  final Duration timeout;
  Future<bool>? _inFlight;

  /// True once new tokens are stored. False if the server refused the refresh token (the
  /// caller then signs out). Throws [NetworkException] when the server can't be reached,
  /// so being offline never signs anyone out.
  Future<bool> refresh() =>
      _inFlight ??= _refresh().whenComplete(() => _inFlight = null);

  Future<bool> _refresh() async {
    final token = await _store.read();
    if (token == null || token.isEmpty) return false;
    final http.Response res;
    try {
      res = await _post('auth/refresh', token);
    } on SocketException catch (e) {
      throw NetworkException(e.message);
    } on TimeoutException {
      throw const NetworkException('Request timed out');
    } on http.ClientException catch (e) {
      throw NetworkException(e.message);
    }
    if (res.statusCode == HttpStatus.ok) {
      final body = jsonDecode(res.body) as Map<String, dynamic>;
      await _session().tokensRefreshed(
        body['access_token'] as String,
        body['refresh_token'] as String,
      );
      return true;
    }
    if (res.statusCode >= 500) {
      throw NetworkException('Server error ${res.statusCode}');
    }
    return false;
  }

  /// Best effort: revoke this device's refresh token on sign-out.
  Future<void> revoke(String token) async {
    try {
      await _post('auth/logout', token);
    } on Object {
      // Offline or server down: the token still expires on its own.
    }
  }

  Future<http.Response> _post(String path, String token) => _client
      .post(
        _base.resolve(path),
        headers: const {
          HttpHeaders.contentTypeHeader: 'application/json; charset=utf-8',
          HttpHeaders.acceptHeader: 'application/json',
        },
        body: jsonEncode({'refresh_token': token}),
      )
      .timeout(timeout);
}
