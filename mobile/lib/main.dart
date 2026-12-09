import 'package:flutter/material.dart';

import 'app/app.dart';
import 'app/di/injection.dart';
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
  runApp(const AutoCareApp(showIntro: true));
}
