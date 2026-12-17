// The FCM token API (getToken, onTokenRefresh, deleteToken) is deprecated in
// firebase_messaging 17 in favour of registration by installation ID, which
// needs a manifest opt-in and turns the token API off. The backend sends to
// tokens, so this keeps using them.
// ignore_for_file: deprecated_member_use

import 'dart:async';

import 'package:firebase_messaging/firebase_messaging.dart';

import '../network/api_client.dart';
import '../session/session_cubit.dart';
import '../session/session_state.dart';

/// Keeps the server's list of this phone's push tokens (`/me/devices`) in
/// step with the session: registers after sign-in and on token refresh,
/// removes it on sign-out.
class PushTokenRegistrar {
  PushTokenRegistrar({
    required this.app,
    required this.api,
    required this.session,
    required this.messaging,
    required this.unregister,
  });

  /// `driver` or `mechanic`: which app the server should push to.
  final String app;
  final ApiClient api;
  final SessionCubit session;
  final FirebaseMessaging messaging;

  /// `DELETE /me/devices/{token}` with the access token of the session that
  /// just ended (the stored one is already cleared by then).
  final Future<void> Function(String fcmToken, String accessToken) unregister;

  String? _accessToken;
  String? _fcmToken;
  final _subs = <StreamSubscription<Object?>>[];

  void start() {
    _onSession(session.state);
    _subs
      ..add(session.stream.listen(_onSession))
      ..add(
        messaging.onTokenRefresh.listen((token) {
          if (session.state.isAuthenticated) unawaited(_register(token));
        }),
      );
  }

  Future<void> stop() async {
    for (final s in _subs) {
      await s.cancel();
    }
    _subs.clear();
  }

  void _onSession(SessionState s) {
    final wasSignedIn = _accessToken != null;
    if (s.isAuthenticated) {
      _accessToken = s.token;
      if (!wasSignedIn) unawaited(_signedIn());
    } else if (s.status == SessionStatus.unauthenticated && wasSignedIn) {
      final access = _accessToken!;
      _accessToken = null;
      unawaited(_signedOut(access));
    }
  }

  Future<void> _signedIn() async {
    try {
      await messaging.requestPermission(); // Android 13+ asks once.
      final token = await messaging.getToken();
      if (token != null) await _register(token);
    } catch (_) {
      // Best effort: no push is better than a broken sign-in.
    }
  }

  Future<void> _register(String token) async {
    try {
      await api.postJson(
        '/api/v1/me/devices',
        body: {'token': token, 'platform': 'android', 'app': app},
        authenticated: true,
      );
      _fcmToken = token;
    } catch (_) {
      // Retried on the next sign-in or token refresh.
    }
  }

  Future<void> _signedOut(String accessToken) async {
    final token = _fcmToken ?? await _tokenOrNull();
    _fcmToken = null;
    try {
      if (token != null) await unregister(token, accessToken);
    } catch (_) {
      // The token is deleted below anyway, so the server drops it later.
    }
    try {
      // A new token for the next account on this phone.
      await messaging.deleteToken();
    } catch (_) {}
  }

  Future<String?> _tokenOrNull() async {
    try {
      return await messaging.getToken();
    } catch (_) {
      return null;
    }
  }
}
