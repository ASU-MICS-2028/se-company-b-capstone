import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/sync/sync_cubit.dart';
import '../../../../core/sync/sync_queue_item.dart';
import '../../../../core/widgets/design_system.dart';
import '../../../../l10n/l10n.dart';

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
              message: context.l10n.syncNeedsAttention(
                snapshot.needsAttentionCount,
              ),
              actionLabel: onOpenVehicle != null
                  ? context.l10n.commonReview
                  : null,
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
                ? context.l10n.syncInProgress
                : context.l10n.syncPending(snapshot.pendingCount),
            actionLabel: snapshot.isSyncing ? null : context.l10n.syncNow,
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
