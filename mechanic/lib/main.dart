import 'package:autocare_mobile/app/app.dart';
import 'package:autocare_mobile/app/di/injection.dart';
import 'package:autocare_mobile/app/push_notifications.dart';
import 'package:autocare_mobile/core/comfort/comfort_cubit.dart';
import 'package:autocare_mobile/core/session/session_cubit.dart';
import 'package:autocare_mobile/core/sync/sync_cubit.dart';
import 'package:autocare_mobile/l10n/l10n.dart';
import 'package:flutter/material.dart';

import 'app/mechanic_router.dart';
import 'features/mechanic_app/di.dart';

/// AutoCare Mechanic: the mechanic's own app (#194, Figma sheet M). It shares
/// the driver app's theme, strings, API client and sign-in from `mobile/`.
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  initDependencies();
  registerMechanicAppFeature(sl);
  await Future.wait([
    sl<SessionCubit>().restore(),
    sl<ComfortCubit>().load(),
    sl<SyncCubit>().initialize(),
  ]);
  final router = MechanicRouter.create(sessionCubit: sl<SessionCubit>());
  await startPushNotifications(
    app: 'mechanic',
    router: router,
    openRoute: MechanicRoutes.requests,
  );
  runApp(
    AutoCareApp(
      showIntro: true,
      router: router,
      onGenerateTitle: (context) => context.l10n.appTitleMechanic,
    ),
  );
}
