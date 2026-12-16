import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme/app_tokens.dart';
import '../../core/theme/app_typography.dart';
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
    return _FloatingTabsScaffold(
      navigationShell: navigationShell,
      iconSize: 22,
      labelsWhenInactive: false,
      showAssistant: true,
      items: [
        (icon: Icons.directions_car_outlined, label: l10n.navGarage),
        (icon: Icons.build_outlined, label: l10n.navMechanics),
        (icon: Icons.person_outline, label: l10n.navAccount),
      ],
    );
  }
}

/// The mechanic's tabs (Figma sheet M, "Floating tabs", e.g. `197:614`):
/// Requests, My listing. With only two tabs, both always show their label.
class MechanicShell extends StatelessWidget {
  const MechanicShell({super.key, required this.navigationShell});

  final StatefulNavigationShell navigationShell;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return _FloatingTabsScaffold(
      navigationShell: navigationShell,
      iconSize: 20,
      labelsWhenInactive: true,
      items: [
        (icon: Icons.build_outlined, label: l10n.mrNavRequests),
        (icon: Icons.person_outline, label: l10n.mrNavListing),
      ],
    );
  }
}

typedef _TabItem = ({IconData icon, String label});

/// A centred bar that hugs its tabs: 8 padding, 6 between tabs, radius 999,
/// `shadow/float`, 18 from the bottom.
class _FloatingTabsScaffold extends StatelessWidget {
  const _FloatingTabsScaffold({
    required this.navigationShell,
    required this.items,
    required this.iconSize,
    required this.labelsWhenInactive,
    this.showAssistant = false,
  });

  final StatefulNavigationShell navigationShell;
  final List<_TabItem> items;
  final double iconSize;
  final bool labelsWhenInactive;

  /// Drivers only: the router sends mechanics away from /assistant.
  final bool showAssistant;

  void _onTap(int index) {
    HapticFeedback.selectionClick();
    navigationShell.goBranch(
      index,
      initialLocation: index == navigationShell.currentIndex,
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;

    return Scaffold(
      body: navigationShell,
      // Scaffold keeps the button above the bottom bar, so it never covers
      // the nav pill.
      floatingActionButton: showAssistant
          ? AutoCareMascotFab(
              tooltip: context.l10n.assistantFabLabel,
              onPressed: () => context.push(AppRoutes.assistant),
            )
          : null,
      bottomNavigationBar: SafeArea(
        minimum: const EdgeInsets.fromLTRB(AppSpacing.xl, 0, AppSpacing.xl, 18),
        child: Center(
          heightFactor: 1,
          child: Container(
            padding: const EdgeInsets.all(AppSpacing.sm),
            decoration: BoxDecoration(
              color: c.surface,
              borderRadius: BorderRadius.circular(AppRadii.pill),
              boxShadow: AppShadows.float,
            ),
            // The bar keeps its height: with Larger text the tabs scale down
            // to fit instead of overflowing it.
            child: SizedBox(
              height: 44 + (iconSize - 20),
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    for (var i = 0; i < items.length; i++) ...[
                      if (i > 0) const SizedBox(width: 6),
                      _Tab(
                        icon: items[i].icon,
                        label: items[i].label,
                        iconSize: iconSize,
                        active: navigationShell.currentIndex == i,
                        showLabel:
                            labelsWhenInactive ||
                            navigationShell.currentIndex == i,
                        onTap: () => _onTap(i),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Tab extends StatelessWidget {
  const _Tab({
    required this.icon,
    required this.label,
    required this.iconSize,
    required this.active,
    required this.showLabel,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final double iconSize;
  final bool active;
  final bool showLabel;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final color = active ? c.onAccent : c.muted;

    Widget tab = Semantics(
      button: true,
      selected: active,
      label: label,
      excludeSemantics: true,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(AppRadii.pill),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 160),
            height: 44 + (iconSize - 20),
            padding: EdgeInsets.symmetric(horizontal: showLabel ? 18 : 16),
            decoration: BoxDecoration(
              color: active ? c.accent : Colors.transparent,
              borderRadius: BorderRadius.circular(AppRadii.pill),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(icon, size: iconSize, color: color),
                if (showLabel) ...[
                  const SizedBox(width: AppSpacing.sm),
                  Text(label, style: AppTypography.label(color)),
                ],
              ],
            ),
          ),
        ),
      ),
    );
    if (!showLabel) tab = Tooltip(message: label, child: tab);
    return tab;
  }
}
