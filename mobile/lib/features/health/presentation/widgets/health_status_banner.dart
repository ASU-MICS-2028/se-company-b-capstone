import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/widgets/app_banner.dart';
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
          HealthInitial() || HealthLoading() => const AppBanner(
            message: 'API: checking…',
            type: AppBannerType.info,
          ),
          HealthLoaded(:final health) => AppBanner(
            message:
                'API: ${health.status} · DB: ${health.db} · v${health.version}',
            type: AppBannerType.success,
          ),
          HealthError() => AppBanner(
            message: 'API: unreachable',
            type: AppBannerType.error,
            actionLabel: 'Retry',
            onAction: () {
              context.read<HealthBloc>().add(const HealthCheckRequested());
            },
          ),
        };
      },
    );
  }
}
