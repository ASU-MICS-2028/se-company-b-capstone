import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';

import '../theme/app_tokens.dart';
import '../theme/app_typography.dart';

/// One tab: its icon and label.
typedef FloatingTabItem = ({IconData icon, String label});

/// A count on a tab's icon, and what a screen reader says for the tab
/// instead of its label, e.g. "Requests, 2 new".
typedef FloatingTabBadge = ({int count, String semanticsLabel});

/// The v2 "Floating tabs" used by both apps (driver `48:105`, mechanic
/// `197:614`). A centred bar that hugs its tabs: 8 padding, 6 between tabs, radius 999,
/// `shadow/float`, 18 from the bottom.
class FloatingTabsScaffold extends StatelessWidget {
  const FloatingTabsScaffold({
    super.key,
    required this.navigationShell,
    required this.items,
    required this.iconSize,
    required this.labelsWhenInactive,
    this.floatingActionButton,
    this.badges = const {},
  });

  final StatefulNavigationShell navigationShell;
  final List<FloatingTabItem> items;
  final double iconSize;

  /// The driver's three tabs show only their icon when inactive; the
  /// mechanic's two always show their label.
  final bool labelsWhenInactive;

  /// Shown above the bar (the driver app's assistant button). Scaffold keeps
  /// it clear of the bottom bar, so it never covers the tabs.
  final Widget? floatingActionButton;
  /// Badges by tab index. A count of 0 shows no badge.
  final Map<int, FloatingTabBadge> badges;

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
      floatingActionButton: floatingActionButton,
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
                        badge: badges[i],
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
    required this.badge,
    required this.active,
    required this.showLabel,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final double iconSize;
  final FloatingTabBadge? badge;
  final bool active;
  final bool showLabel;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final color = active ? c.onAccent : c.muted;
    final badge = (this.badge?.count ?? 0) > 0 ? this.badge : null;

    Widget tab = Semantics(
      button: true,
      selected: active,
      label: badge?.semanticsLabel ?? label,
      // excludeSemantics drops the InkWell's own tap, so the tab has to
      // offer it here, or TalkBack can focus the tab but not open it.
      onTap: onTap,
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
                Badge(
                  isLabelVisible: badge != null,
                  label: Text('${badge?.count ?? 0}'),
                  backgroundColor: c.overdue,
                  textColor: c.surface,
                  child: Icon(icon, size: iconSize, color: color),
                ),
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
    // The label is already the tab's semantics label, so the tooltip is for
    // sight only: TalkBack and VoiceOver read the name once.
    if (!showLabel) {
      tab = Tooltip(message: label, excludeFromSemantics: true, child: tab);
    }
    return tab;
  }
}
