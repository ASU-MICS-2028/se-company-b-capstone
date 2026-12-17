// The FCM token API (getToken, onTokenRefresh, deleteToken) is deprecated in
// firebase_messaging 17 in favour of registration by installation ID, which
// needs a manifest opt-in and turns the token API off. The backend sends to
// tokens, so this keeps using them.
// ignore_for_file: deprecated_member_use

import 'dart:async';
import 'dart:convert';

import 'package:autocare_mobile/core/network/api_client.dart';
import 'package:autocare_mobile/core/push/push_token_registrar.dart';
import 'package:autocare_mobile/core/session/session_cubit.dart';
import 'package:autocare_mobile/core/storage/token_storage.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:mocktail/mocktail.dart';

class _MockMessaging extends Mock implements FirebaseMessaging {}

class _FakeSettings extends Fake implements NotificationSettings {}

class _MemoryTokens implements TokenStorage {
  String? token;
  @override
  Future<String?> readToken() async => token;
  @override
  Future<void> saveToken(String value) async => token = value;
  @override
  Future<void> clearToken() async => token = null;
}

void main() {
  late _MockMessaging messaging;
  late StreamController<String> refreshes;
  late _MemoryTokens tokens;
  late SessionCubit session;
  late List<http.Request> posted;
  late List<(String, String)> removed;
  late PushTokenRegistrar registrar;

  setUp(() {
    messaging = _MockMessaging();
    refreshes = StreamController<String>.broadcast();
    when(() => messaging.onTokenRefresh).thenAnswer((_) => refreshes.stream);
    when(
      () => messaging.requestPermission(),
    ).thenAnswer((_) async => _FakeSettings());
    when(() => messaging.getToken()).thenAnswer((_) async => 'fcm-1');
    when(() => messaging.deleteToken()).thenAnswer((_) async {});
    tokens = _MemoryTokens();
    session = SessionCubit(tokens);
    posted = [];
    removed = [];
    final api = ApiClient(
      client: MockClient((req) async {
        posted.add(req);
        return http.Response('', 204);
      }),
      baseUrl: 'https://api.test',
      tokenProvider: tokens.readToken,
    );
    registrar = PushTokenRegistrar(
      app: 'mechanic',
      api: api,
      session: session,
      messaging: messaging,
      unregister: (fcm, access) async => removed.add((fcm, access)),
    );
  });

  tearDown(() async {
    await registrar.stop();
    await session.close();
    await refreshes.close();
  });

  Future<void> settle() => Future<void>.delayed(Duration.zero);

  test(
    'registers after sign-in, on refresh, and removes on sign-out',
    () async {
      registrar.start();
      await session.restore(); // signed out: nothing to register
      await settle();
      expect(posted, isEmpty);

      await session.signedIn('access-1');
      await settle();
      verify(() => messaging.requestPermission()).called(1);
      expect(posted, hasLength(1));
      expect(
        posted.single.url.toString(),
        'https://api.test/api/v1/me/devices',
      );
      expect(posted.single.headers['Authorization'], 'Bearer access-1');
      expect(jsonDecode(posted.single.body), {
        'token': 'fcm-1',
        'platform': 'android',
        'app': 'mechanic',
      });

      await session.tokensRefreshed('access-2', 'refresh-2');
      await settle();
      expect(posted, hasLength(1)); // same session: no re-register

      refreshes.add('fcm-2');
      await settle();
      expect(posted, hasLength(2));
      expect(jsonDecode(posted.last.body)['token'], 'fcm-2');

      await session.signedOut();
      await settle();
      expect(removed, [('fcm-2', 'access-2')]);
      verify(() => messaging.deleteToken()).called(1);

      refreshes.add('fcm-3'); // signed out: not sent
      await settle();
      expect(posted, hasLength(2));
    },
  );

  test('already signed in at start registers straight away', () async {
    await session.signedIn('access-1');
    registrar.start();
    await settle();
    expect(posted, hasLength(1));
  });

  test('a failed registration never breaks sign-in', () async {
    when(() => messaging.getToken()).thenThrow(Exception('no play services'));
    registrar.start();
    await session.signedIn('access-1');
    await settle();
    expect(posted, isEmpty);
  });
}
