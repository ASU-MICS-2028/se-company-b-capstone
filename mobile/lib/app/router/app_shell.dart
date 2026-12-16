import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../core/widgets/floating_tabs.dart';
import '../../features/assistant/presentation/widgets/autocare_mascot_fab.dart';
import '../../l10n/l10n.dart';
import 'app_router.dart';

/// The driver's tabs, matching the v2 driver screens' "Floating tabs" (e.g.
/// `48:105`): Garage (cars, reminders, history), Mechanics (search), Account.
/// The active tab is an accent pill with its icon and label; the others show
/// only their icon (with the label as a tooltip and for screen readers).
class AppShell extends StatelessWidget {
  const AppShell({super.key, required this.navigationShell});

  final StatefulNavigationShell navigationShell;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return FloatingTabsScaffold(
      navigationShell: navigationShell,
      iconSize: 22,
      labelsWhenInactive: false,
      floatingActionButton: AutoCareMascotFab(
        tooltip: l10n.assistantFabLabel,
        onPressed: () => context.push(AppRoutes.assistant),
      ),
      items: [
        (icon: Icons.directions_car_outlined, label: l10n.navGarage),
        (icon: Icons.build_outlined, label: l10n.navMechanics),
        (icon: Icons.person_outline, label: l10n.navAccount),
      ],
    );
  }
}
