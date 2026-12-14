import 'dart:async';

import 'package:autocare_mobile/app/theme/app_theme.dart';
import 'package:autocare_mobile/features/splash/presentation/widgets/splash_intro.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import '../../helpers/localized_material_app.dart';

void main() {
  final overlay = find.byKey(SplashIntro.overlayKey);

  Widget harness({
    bool Function()? isReady,
    Stream<Object?>? readyChanges,
    VoidCallback? onFinished,
    ThemeMode themeMode = ThemeMode.light,
  }) {
    return localizedMaterialApp(
      theme: AppTheme.light(),
      darkTheme: AppTheme.dark(),
      themeMode: themeMode,
      home: SplashIntro(
        isReady: isReady,
        readyChanges: readyChanges,
        onFinished: onFinished,
        child: const Scaffold(body: Text('First screen')),
      ),
    );
  }

  testWidgets('first screen is built underneath from the start', (
    tester,
  ) async {
    await tester.pumpWidget(harness());

    expect(find.text('First screen'), findsOneWidget);
    expect(overlay, findsOneWidget);
  });

  testWidgets('plays once and removes itself in under 1.5 s', (tester) async {
    var finished = 0;
    await tester.pumpWidget(harness(onFinished: () => finished++));
    await tester.pump();

    await tester.pump(const Duration(milliseconds: 1000));
    expect(overlay, findsOneWidget, reason: 'still zooming at 1.0 s');

    await tester.pump(const Duration(milliseconds: 400));
    await tester.pump();
    expect(overlay, findsNothing);
    expect(find.text('First screen'), findsOneWidget);
    expect(finished, 1);
  });

  testWidgets('also plays in dark mode', (tester) async {
    await tester.pumpWidget(harness(themeMode: ThemeMode.dark));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 1400));
    await tester.pump();

    expect(overlay, findsNothing);
  });

  testWidgets('tap skips straight to the zoom', (tester) async {
    await tester.pumpWidget(harness());
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));

    await tester.tap(overlay);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));
    await tester.pump();

    expect(overlay, findsNothing, reason: 'done 0.7 s after launch');
  });

  testWidgets('holds before the zoom until the app is ready', (tester) async {
    var ready = false;
    final changes = StreamController<Object?>.broadcast();
    addTearDown(changes.close);

    await tester.pumpWidget(
      harness(isReady: () => ready, readyChanges: changes.stream),
    );
    await tester.pump();
    for (var i = 0; i < 30; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(overlay, findsOneWidget, reason: 'waits while not ready');

    ready = true;
    changes.add(null);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));
    await tester.pump();

    expect(overlay, findsNothing);
  });

  testWidgets('reduce motion gets a short fade instead', (tester) async {
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);

    await tester.pumpWidget(harness());
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pump();

    expect(overlay, findsNothing);
  });
}
