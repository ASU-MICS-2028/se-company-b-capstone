import 'package:autocare_mobile/core/widgets/floating_tabs.dart';
import 'package:autocare_mobile/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

/// The mechanic's tabs (Figma sheet M, "Floating tabs", e.g. `197:614`):
/// Requests, My listing. With only two tabs, both always show their label.
class MechanicShell extends StatelessWidget {
  const MechanicShell({super.key, required this.navigationShell});

  final StatefulNavigationShell navigationShell;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return FloatingTabsScaffold(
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
