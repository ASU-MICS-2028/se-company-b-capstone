import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../bloc/health_bloc.dart';
import '../bloc/health_event.dart';
import '../bloc/health_state.dart';

class HealthStatusBanner extends StatelessWidget {
  const HealthStatusBanner({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<HealthBloc, HealthState>(
      builder: (context, state) {
        return switch (state) {
          HealthInitial() || HealthLoading() => const Text('API: checking…'),
          HealthLoaded(:final health) => Text(
            'API: ${health.status} · DB: ${health.db} · v${health.version}',
          ),
          HealthError() => Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('API: unreachable'),
              const SizedBox(width: 12),
              TextButton(
                onPressed: () {
                  context.read<HealthBloc>().add(const HealthCheckRequested());
                },
                child: const Text('Retry'),
              ),
            ],
          ),
        };
      },
    );
  }
}
