import 'package:flutter/material.dart';

import 'api/health_service.dart';
import 'widgets/health_status.dart';

void main() {
  runApp(const AutoCareApp());
}

class AutoCareApp extends StatelessWidget {
  const AutoCareApp({super.key, this.loadHealth});

  final HealthLoader? loadHealth;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Nkenten AutoCare',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF0E7C66)),
        useMaterial3: true,
      ),
      home: HomePage(loadHealth: loadHealth),
    );
  }
}

class HomePage extends StatelessWidget {
  const HomePage({super.key, this.loadHealth});

  final HealthLoader? loadHealth;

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
            HealthStatus(loadHealth: loadHealth),
          ],
        ),
      ),
    );
  }
}
