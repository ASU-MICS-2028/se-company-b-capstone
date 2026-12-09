import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/sync/sync_cubit.dart';
import '../../../../core/sync/sync_queue_item.dart';
import '../../../../core/widgets/design_system.dart';

/// Compact Garage-level banner surfaced when offline writes are queued or need attention.
class SyncStatusBanner extends StatelessWidget {
  const SyncStatusBanner({super.key, this.onOpenVehicle});

  final ValueChanged<int>? onOpenVehicle;

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<SyncCubit, SyncQueueSnapshot>(
      builder: (context, snapshot) {
        if (!snapshot.hasUnsyncedWork) {
          return const SizedBox.shrink();
        }

        if (snapshot.needsAttentionCount > 0) {
          final first = snapshot.needsAttentionItems.first;
          return Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.base),
            child: AppBanner(
              type: AppBannerType.warning,
              message: snapshot.needsAttentionCount == 1
                  ? '1 saved service needs your confirmation before it can sync.'
                  : '${snapshot.needsAttentionCount} saved services need your confirmation.',
              actionLabel: onOpenVehicle != null ? 'Review' : null,
              onAction: onOpenVehicle != null
                  ? () => onOpenVehicle!(first.vehicleId)
                  : null,
            ),
          );
        }

        return Padding(
          padding: const EdgeInsets.only(bottom: AppSpacing.base),
          child: AppBanner(
            type: AppBannerType.offline,
            message: snapshot.isSyncing
                ? 'Syncing saved changes...'
                : snapshot.pendingCount == 1
                    ? "1 service saved on your phone. It'll sync when you're back online."
                    : "${snapshot.pendingCount} services saved on your phone. They'll sync when you're back online.",
            actionLabel: snapshot.isSyncing ? null : 'Sync now',
            onAction: snapshot.isSyncing
                ? null
                : () {
                    HapticFeedback.lightImpact();
                    context.read<SyncCubit>().syncNow();
                  },
          ),
        );
      },
    );
  }
}
