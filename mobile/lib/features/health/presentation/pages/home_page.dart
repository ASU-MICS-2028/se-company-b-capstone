import 'package:flutter/material.dart';

import '../../../../core/widgets/design_system.dart';
import '../widgets/health_status_banner.dart';

class HomePage extends StatelessWidget {
  const HomePage({super.key});

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Scaffold(
      appBar: AppBar(title: const Text('Nkenten AutoCare')),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const AppWovenBand(),
          Padding(
            padding: const EdgeInsets.all(AppSpacing.xl),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Nkenten AutoCare', style: AppTypography.h1(c.ink)),
                const SizedBox(height: AppSpacing.sm),
                Text(
                  'Track servicing, get maintenance reminders, find assessed mechanics.',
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
