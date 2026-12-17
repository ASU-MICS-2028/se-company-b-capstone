import 'dart:convert';
import 'dart:io';

import 'package:autocare_mobile/core/error/exceptions.dart';
import 'package:autocare_mobile/core/network/api_client.dart';
import 'package:autocare_mobile/core/session/session_cubit.dart';
import 'package:autocare_mobile/core/session/session_refresher.dart';
import 'package:autocare_mobile/core/session/session_state.dart';
import 'package:autocare_mobile/core/storage/refresh_token_store.dart';
import 'package:autocare_mobile/core/storage/token_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

class _MemoryTokens implements TokenStorage {
  String? token;
  @override
  Future<String?> readToken() async => token;
  @override
  Future<void> saveToken(String t) async => token = t;
  @override
  Future<void> clearToken() async => token = null;
}

class _MemoryRefresh extends RefreshTokenStore {
  String? value;
  @override
  Future<String?> read() async => value;
  @override
  Future<void> save(String token) async => value = token;
  @override
  Future<void> clear() async => value = null;
}

const _base = 'http://api.test/api/v1';

/// A fake server: `/auth/refresh` swaps `r1` for (`a2`, `r2`) once; `/me` needs `a2`.
class _Server {
  int refreshCalls = 0;
  final revoked = <String>[];
  bool down = false;

  late final client = MockClient((req) async {
    if (down) throw const SocketException('offline');
    if (req.url.path.endsWith('/auth/refresh')) {
      refreshCalls++;
      final sent = (jsonDecode(req.body) as Map)['refresh_token'];
      if (sent != 'r1') {
        return http.Response('{"error":{"code":"invalid_refresh_token"}}', 401);
      }
      return http.Response(
        jsonEncode({
          'access_token': 'a2',
          'refresh_token': 'r2',
          'expires_in': 1,
          'user': {},
        }),
        200,
      );
    }
    if (req.url.path.endsWith('/auth/logout')) {
      revoked.add((jsonDecode(req.body) as Map)['refresh_token'] as String);
      return http.Response('', 204);
    }
    final ok = req.headers[HttpHeaders.authorizationHeader] == 'Bearer a2';
    return ok
        ? http.Response('{"id":1}', 200)
        : http.Response('{"error":{"code":"unauthorized","message":"x"}}', 401);
  });
}

void main() {
  late _Server server;
  late _MemoryTokens tokens;
  late _MemoryRefresh refresh;
  late SessionCubit session;
  late SessionRefresher refresher;
  late ApiClient api;

  setUp(() async {
    server = _Server();
    tokens = _MemoryTokens();
    refresh = _MemoryRefresh();
    late final SessionRefresher r;
    session = SessionCubit(
      tokens,
      refreshStore: refresh,
      revoke: (t) => r.revoke(t),
    );
    r = refresher = SessionRefresher(
      client: server.client,
      baseUrl: _base,
      store: refresh,
      session: () => session,
    );
    api = ApiClient(
      client: server.client,
      baseUrl: _base,
      tokenProvider: tokens.readToken,
      onRefresh: refresher.refresh,
      onUnauthorized: session.signedOut,
    );
    await session.signedIn('a1', refreshToken: 'r1');
  });

  test('an expired access token is refreshed and the call retried', () async {
    expect(await api.getJson('me', authenticated: true), {'id': 1});
    expect((tokens.token, refresh.value), ('a2', 'r2'));
    expect(session.state, const SessionState.authenticated('a2'));
  });

  test('calls that hit 401 together share one refresh', () async {
    await Future.wait([
      api.getJson('me', authenticated: true),
      api.getJson('me', authenticated: true),
    ]);
    expect(server.refreshCalls, 1);
  });

  test('a refused refresh token signs the user out', () async {
    refresh.value = 'stolen-or-expired';
    await expectLater(
      api.getJson('me', authenticated: true),
      throwsA(isA<ApiException>()),
    );
    expect(session.state, const SessionState.unauthenticated());
    expect((tokens.token, refresh.value), (null, null));
  });

  test('being offline during a refresh never signs anyone out', () async {
    server.down = true;
    await expectLater(refresher.refresh(), throwsA(isA<NetworkException>()));
    expect(session.state.isAuthenticated, isTrue);
    expect(refresh.value, 'r1');
  });

  test('signing out revokes the refresh token on the server', () async {
    await session.signedOut();
    await Future<void>.delayed(Duration.zero);
    expect(server.revoked, ['r1']);
    expect(refresh.value, isNull);
  });
}
