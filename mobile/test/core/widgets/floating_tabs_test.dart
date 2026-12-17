import 'package:autocare_mobile/app/theme/app_theme.dart';
import 'package:autocare_mobile/core/widgets/floating_tabs.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import '../../helpers/a11y.dart';

void main() {
  Future<void> pumpTabs(
    WidgetTester tester, {
    Map<int, FloatingTabBadge> badges = const {},
  }) async {
    GoRoute page(String path) =>
        GoRoute(path: path, builder: (_, _) => const SizedBox());
    final router = GoRouter(
      initialLocation: '/b',
      routes: [
        StatefulShellRoute.indexedStack(
          builder: (context, state, shell) => FloatingTabsScaffold(
            navigationShell: shell,
            iconSize: 20,
            labelsWhenInactive: true,
            items: const [
              (icon: Icons.build_outlined, label: 'Requests'),
              (icon: Icons.person_outline, label: 'My listing'),
            ],
            badges: badges,
          ),
          branches: [
            StatefulShellBranch(routes: [page('/a')]),
            StatefulShellBranch(routes: [page('/b')]),
          ],
        ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      MaterialApp.router(theme: AppTheme.light(), routerConfig: router),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('a tab badge shows its count and is read with the tab', (
    tester,
  ) async {
    await pumpTabs(
      tester,
      badges: {0: (count: 2, semanticsLabel: 'Requests, 2 new')},
    );
    expect(find.text('2'), findsOneWidget);
    expect(find.bySemanticsLabel('Requests, 2 new'), findsOneWidget);
    await expectAccessible(tester);
  });

  testWidgets('a count of 0, or no badge, shows nothing', (tester) async {
    await pumpTabs(
      tester,
      badges: {0: (count: 0, semanticsLabel: 'Requests, 0 new')},
    );
    expect(find.text('0'), findsNothing);
    expect(find.bySemanticsLabel('Requests'), findsOneWidget);

    await pumpTabs(tester);
    expect(find.bySemanticsLabel('Requests'), findsOneWidget);
  });
}
