import 'package:flutter/material.dart';

import '../../../../core/widgets/design_system.dart';
import '../widgets/health_status_banner.dart';
import '../../../../l10n/l10n.dart';

class HomePage extends StatelessWidget {
  const HomePage({super.key});

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Scaffold(
      appBar: AppBar(title: Text(context.l10n.appTitle)),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const AppWovenBand(),
          Padding(
            padding: const EdgeInsets.all(AppSpacing.xl),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(context.l10n.appTitle, style: AppTypography.h1(c.ink)),
                const SizedBox(height: AppSpacing.sm),
                Text(
                  context.l10n.homeTagline,
                  style: AppTypography.body(c.muted),
                ),
                const SizedBox(height: AppSpacing.base),
                const HealthStatusBanner(),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
