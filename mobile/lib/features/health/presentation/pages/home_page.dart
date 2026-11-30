import 'package:flutter/material.dart';

import '../widgets/health_status_banner.dart';

class HomePage extends StatelessWidget {
  const HomePage({super.key});

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(title: const Text('Nkenten AutoCare')),
      body: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Nkenten AutoCare', style: textTheme.headlineMedium),
            const SizedBox(height: 8),
            Text(
              'Track servicing, get maintenance reminders, find assessed mechanics.',
              style: textTheme.bodyLarge,
            ),
            const SizedBox(height: 16),
            const HealthStatusBanner(),
          ],
        ),
      ),
    );
  }
}
