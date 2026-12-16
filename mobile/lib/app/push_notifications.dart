import 'dart:io';

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:http/http.dart' as http;

import '../core/config/env.dart';
import '../core/network/api_client.dart';
import '../core/push/push_focus.dart';
import '../core/push/push_token_registrar.dart';
import '../core/session/session_cubit.dart';
import '../l10n/l10n.dart';
import 'di/injection.dart';

/// Starts Firebase Cloud Messaging for [app] (`driver` or `mechanic`).
///
/// Android only: iOS will not get push, so elsewhere this does nothing. A tapped notification opens [openRoute];
/// one that arrives while the app is open shows a snackbar with an Open
/// action. Call before `runApp`.
Future<void> startPushNotifications({
  required String app,
  required GoRouter router,
  required String openRoute,
}) async {
  if (kIsWeb || !Platform.isAndroid) return;
  try {
    await Firebase.initializeApp();
  } catch (_) {
    return; // No Firebase config: the app works without push.
  }
  final messaging = FirebaseMessaging.instance;
  PushTokenRegistrar(
    app: app,
    api: sl<ApiClient>(),
    session: sl<SessionCubit>(),
    messaging: messaging,
    unregister: (token, access) => sl<http.Client>().delete(
      Uri.parse(
        '${AppEnv.apiBaseUrl}/api/v1/me/devices/${Uri.encodeComponent(token)}',
      ),
      headers: {HttpHeaders.authorizationHeader: 'Bearer $access'},
    ),
  ).start();

  // Open the screen and the very request the push is about.
  void open(RemoteMessage m) {
    pushFocusRequest.value = int.tryParse('${m.data['request_id']}');
    router.go(openRoute);
  }

  FirebaseMessaging.onMessageOpenedApp.listen(open);
  final initial = await messaging.getInitialMessage();
  if (initial != null) {
    WidgetsBinding.instance.addPostFrameCallback((_) => open(initial));
  }
  FirebaseMessaging.onMessage.listen(
    (m) => _showBanner(router, m, () => open(m)),
  );
}

/// A push that arrives while the app is open: Android shows nothing itself.
void _showBanner(GoRouter router, RemoteMessage message, VoidCallback open) {
  final context = router.routerDelegate.navigatorKey.currentContext;
  final n = message.notification;
  if (context == null || n == null) return;
  ScaffoldMessenger.maybeOf(context)?.showSnackBar(
    SnackBar(
      content: Text([n.title, n.body].whereType<String>().join('\n')),
      action: SnackBarAction(label: context.l10n.pushOpen, onPressed: open),
    ),
  );
}
