import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme/app_tokens.dart';
import '../../core/theme/app_typography.dart';
import '../../l10n/l10n.dart';

/// Persistent floating pill bottom navigation matching Figma `7:948` (`Bottom tabs`, `8:1089`):
/// Garage (cars, reminders, history), Mechanics (search), Account.
class AppShell extends StatelessWidget {
  const AppShell({super.key, required this.navigationShell});

  final StatefulNavigationShell navigationShell;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return _PillTabScaffold(
      navigationShell: navigationShell,
      items: [
        (icon: Icons.directions_car_outlined, label: l10n.navGarage),
        (icon: Icons.build_outlined, label: l10n.navMechanics),
        (icon: Icons.person_outline, label: l10n.navAccount),
      ],
    );
  }
}

/// The mechanic's tabs (Figma sheet M, "Floating tabs"): Requests, My listing.
class MechanicShell extends StatelessWidget {
  const MechanicShell({super.key, required this.navigationShell});

  final StatefulNavigationShell navigationShell;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return _PillTabScaffold(
      navigationShell: navigationShell,
      items: [
        (icon: Icons.build_outlined, label: l10n.mrNavRequests),
        (icon: Icons.person_outline, label: l10n.mrNavListing),
      ],
    );
  }
}

typedef _TabItem = ({IconData icon, String label});

class _PillTabScaffold extends StatelessWidget {
  const _PillTabScaffold({required this.navigationShell, required this.items});

  final StatefulNavigationShell navigationShell;
  final List<_TabItem> items;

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
      bottomNavigationBar: SafeArea(
        minimum: const EdgeInsets.fromLTRB(12, 0, 12, 12),
        child: Container(
          height: 64,
          padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 4),
          decoration: BoxDecoration(
            color: c.surface,
            borderRadius: BorderRadius.circular(AppRadii.navPill),
            boxShadow: AppShadows.float,
          ),
          child: Row(
            children: [
              for (var i = 0; i < items.length; i++)
                Expanded(
                  child: _BottomTabItem(
                    icon: items[i].icon,
                    label: items[i].label,
                    active: navigationShell.currentIndex == i,
                    onTap: () => _onTap(i),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _BottomTabItem extends StatelessWidget {
  const _BottomTabItem({
    required this.icon,
    required this.label,
    required this.active,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final color = active ? c.accent : c.muted;

    return Semantics(
      button: true,
      selected: active,
      label: label,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppRadii.navPill),
        // The bar has a fixed height: with Larger text the icon and label
        // scale down to fit instead of overflowing it.
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              AnimatedContainer(
                duration: const Duration(milliseconds: 160),
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: active ? c.card : Colors.transparent,
                  borderRadius: BorderRadius.circular(AppRadii.pill),
                ),
                child: Icon(icon, size: 22, color: color),
              ),
              const SizedBox(height: 2),
              Text(label, style: AppTypography.caption(color)),
            ],
          ),
        ),
      ),
    );
  }
}
