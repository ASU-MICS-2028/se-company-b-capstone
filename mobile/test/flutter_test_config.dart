import 'dart:async';

import 'package:autocare_mobile/features/assistant/presentation/widgets/autocare_mascot_fab.dart';

/// Runs before every test file.
Future<void> testExecutable(FutureOr<void> Function() testMain) async {
  AutoCareMascotFab.animate = false;
  await testMain();
}
