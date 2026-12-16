import 'package:flutter/material.dart';

import 'app/app.dart';
import 'app/di/injection.dart';
import 'app/push_notifications.dart';
import 'app/router/app_router.dart';
import 'core/comfort/comfort_cubit.dart';
import 'core/session/session_cubit.dart';
import 'core/sync/sync_cubit.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  initDependencies();
  await Future.wait([
    sl<SessionCubit>().restore(),
    sl<ComfortCubit>().load(),
    sl<SyncCubit>().initialize(),
  ]);
  final router = AppRouter.create(sessionCubit: sl<SessionCubit>());
  // Request answers open Garage until drivers have a "My requests" screen.
  await startPushNotifications(
    app: 'driver',
    router: router,
    openRoute: AppRoutes.garage,
  );
  runApp(AutoCareApp(showIntro: true, router: router));
}
