import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/widgets/design_system.dart';
import '../../domain/entities/service_log_entity.dart';
import '../../domain/validators/service_log_validator.dart';
import '../cubit/service_history_cubit.dart';
import '../cubit/service_history_state.dart';
import '../../../../l10n/enum_labels.dart';
import '../../../../l10n/formatters.dart';
import '../../../../l10n/l10n.dart';
import '../../../../l10n/failure_messages.dart';

/// Car Details → History tab body matching Figma D5 & G8 (`51:404`, `170:761`).
class ServiceHistorySection extends StatelessWidget {
  const ServiceHistorySection({
    super.key,
    required this.onLogService,
    required this.onRetry,
    this.onConflictResolved,
  });

  final VoidCallback onLogService;
  final VoidCallback onRetry;
  final VoidCallback? onConflictResolved;

  Future<void> _showEditOdometerDialog(
    BuildContext context,
    ServiceLogEntity log,
  ) async {
    final c = context.colors;
    final controller = TextEditingController(
      text: log.odometerKm != null ? '${log.odometerKm}' : '',
    );
    String? errorText;

    final updatedKm = await showDialog<int?>(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setState) {
            return AlertDialog(
              backgroundColor: c.surface,
              title: Text(
                context.l10n.historyChangeOdometer,
                style: AppTypography.h2(c.ink),
              ),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    context.l10n.historyEnterRightReading(
                      serviceHistoryLabel(context.l10n, log.serviceKey),
                    ),
                    style: AppTypography.small(c.muted),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: controller,
                    keyboardType: TextInputType.number,
                    inputFormatters: [
                      FilteringTextInputFormatter.allow(RegExp(r'[\d\s,]')),
                    ],
                    decoration: InputDecoration(
                      hintText: context.l10n.commonOdometerHint,
                      errorText: errorText,
                    ),
                  ),
                ],
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(dialogContext).pop(-1),
                  child: Text(
                    context.l10n.commonCancel,
                    style: AppTypography.label(c.muted),
                  ),
                ),
                TextButton(
                  onPressed: () {
                    final parsed = ServiceLogValidator.parseOptionalOdometer(
                      controller.text,
                    );
                    if (parsed.error != null) {
                      setState(
                        () => errorText = odometerErrorText(
                          context.l10n,
                          parsed.error!,
                          serviceLog: true,
                        ),
                      );
                      return;
                    }
                    Navigator.of(dialogContext).pop(parsed.value);
                  },
                  child: Text(
                    context.l10n.historySaveAndSync,
                    style: AppTypography.label(c.accent),
                  ),
                ),
              ],
            );
          },
        );
      },
    );
    controller.dispose();

    if (updatedKm == -1 || !context.mounted || log.clientId == null) return;
    await context.read<ServiceHistoryCubit>().updateConflictOdometer(
      log.clientId!,
      updatedKm,
    );
    onConflictResolved?.call();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;

    return BlocBuilder<ServiceHistoryCubit, ServiceHistoryState>(
      builder: (context, state) {
        if (state.status == ServiceHistoryStatus.loading &&
            state.logs.isEmpty) {
          return const Column(
            children: [
              AppSkeletonBlock(height: 76, radius: AppRadii.banner),
              SizedBox(height: AppSpacing.md),
              AppSkeletonBlock(height: 76, radius: AppRadii.banner),
            ],
          );
        }

        if (state.status == ServiceHistoryStatus.error && state.logs.isEmpty) {
          return Column(
            children: [
              AppBanner(
                type: AppBannerType.error,
                message: state.error == null
                    ? context.l10n.historyLoadError
                    : failureMessage(context.l10n, state.error!),
                actionLabel: context.l10n.commonRetry,
                onAction: onRetry,
              ),
              const SizedBox(height: AppSpacing.base),
              AppButton(
                label: context.l10n.logAService,
                onPressed: onLogService,
              ),
            ],
          );
        }

        if (state.logs.isEmpty) {
          return Container(
            width: double.infinity,
            padding: const EdgeInsets.all(AppSpacing.lg),
            decoration: BoxDecoration(
              color: c.surface,
              borderRadius: BorderRadius.circular(AppRadii.banner),
              boxShadow: AppShadows.card,
            ),
            child: Column(
              children: [
                Text(
                  context.l10n.historyEmptyTitle,
                  style: AppTypography.label(c.ink),
                ),
                const SizedBox(height: 6),
                Text(
                  context.l10n.historyEmptyBody,
                  textAlign: TextAlign.center,
                  style: AppTypography.small(c.muted),
                ),
                const SizedBox(height: AppSpacing.base),
                AppButton(
                  label: context.l10n.logAService,
                  onPressed: onLogService,
                ),
              ],
            ),
          );
        }

        final attentionLogs = state.logs
            .where((l) => l.needsAttention)
            .toList();
        final regularLogs = state.logs.where((l) => !l.needsAttention).toList();

        // Deduplicate conflict cards by clientId (a multi-service log shares one queue item).
        final seenClients = <String>{};
        final uniqueAttention = <ServiceLogEntity>[];
        for (final log in attentionLogs) {
          final key = log.clientId ?? '${log.id}';
          if (seenClients.add(key)) {
            uniqueAttention.add(log);
          }
        }

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (state.pendingCount > 0) ...[
              AppBanner(
                type: AppBannerType.offline,
                message: state.isSyncing
                    ? context.l10n.historySyncing
                    : context.l10n.commonSavedOffline,
                actionLabel: state.isSyncing ? null : context.l10n.syncNow,
                onAction: state.isSyncing
                    ? null
                    : () {
                        HapticFeedback.lightImpact();
                        context.read<ServiceHistoryCubit>().syncNow();
                      },
              ),
              const SizedBox(height: AppSpacing.base),
            ],
            for (final conflict in uniqueAttention) ...[
              _NeedsAttentionCard(
                log: conflict,
                onConfirm: conflict.clientId == null
                    ? null
                    : () async {
                        HapticFeedback.lightImpact();
                        await context
                            .read<ServiceHistoryCubit>()
                            .confirmConflict(conflict.clientId!);
                        onConflictResolved?.call();
                      },
                onChange: conflict.clientId == null
                    ? null
                    : () => _showEditOdometerDialog(context, conflict),
                onDiscard: conflict.clientId == null
                    ? null
                    : () async {
                        await context
                            .read<ServiceHistoryCubit>()
                            .discardConflict(conflict.clientId!);
                        onConflictResolved?.call();
                      },
              ),
              const SizedBox(height: AppSpacing.base),
            ],
            if (regularLogs.isNotEmpty) ...[
              Text(
                context.l10n.historyHeading,
                style: AppTypography.overline(c.muted),
              ),
              const SizedBox(height: AppSpacing.sm),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 12,
                ),
                decoration: BoxDecoration(
                  color: c.surface,
                  borderRadius: BorderRadius.circular(AppRadii.banner),
                  boxShadow: AppShadows.card,
                ),
                child: Column(
                  children: [
                    for (var i = 0; i < regularLogs.length; i++) ...[
                      _ServiceHistoryRow(log: regularLogs[i]),
                      if (i < regularLogs.length - 1) ...[
                        const SizedBox(height: 12),
                      ],
                    ],
                  ],
                ),
              ),
            ],
            const SizedBox(height: AppSpacing.base),
            AppButton(label: context.l10n.logAService, onPressed: onLogService),
          ],
        );
      },
    );
  }
}

class _ServiceHistoryRow extends StatelessWidget {
  const _ServiceHistoryRow({required this.log});

  final ServiceLogEntity log;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final dateText = formatDisplayDate(
      Localizations.localeOf(context),
      log.serviceDate,
    );
    final parts = <String>[
      dateText,
      if (log.odometerKm != null)
        '${ServiceLogValidator.formatKm(log.odometerKm!)} km',
      if (log.isPending) context.l10n.historyWaitingToSync,
    ];

    return Row(
      children: [
        Container(
          width: 32,
          height: 32,
          decoration: BoxDecoration(
            color: log.isPending ? c.warnTint : c.okTint,
            shape: BoxShape.circle,
          ),
          alignment: Alignment.center,
          child: Icon(
            log.isPending ? Icons.schedule_rounded : Icons.check_rounded,
            size: 16,
            color: log.isPending ? c.warn : c.ok,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                serviceHistoryLabel(context.l10n, log.serviceKey),
                style: AppTypography.label(c.ink),
              ),
              const SizedBox(height: 2),
              Text(
                parts.join(' · '),
                style: AppTypography.caption(log.isPending ? c.warn : c.muted),
              ),
              if (log.notes != null && log.notes!.trim().isNotEmpty) ...[
                const SizedBox(height: 2),
                Text(
                  log.notes!.trim(),
                  style: AppTypography.caption(c.muted),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

class _NeedsAttentionCard extends StatelessWidget {
  const _NeedsAttentionCard({
    required this.log,
    required this.onConfirm,
    required this.onChange,
    required this.onDiscard,
  });

  final ServiceLogEntity log;
  final VoidCallback? onConfirm;
  final VoidCallback? onChange;
  final VoidCallback? onDiscard;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final kmLabel = log.odometerKm != null
        ? '${ServiceLogValidator.formatKm(log.odometerKm!)} km'
        : context.l10n.historyThisReading;
    final isConflict409 =
        log.conflictCode == 'odometer_lower_than_latest' ||
        log.conflictCode == 'odometer_jump_unusual';

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppSpacing.base),
      decoration: BoxDecoration(
        color: c.surface,
        borderRadius: BorderRadius.circular(AppRadii.banner),
        border: Border.all(color: c.warn, width: 1.5),
        boxShadow: AppShadows.card,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: c.warnTint,
                  shape: BoxShape.circle,
                ),
                alignment: Alignment.center,
                child: Text('!', style: AppTypography.captionBold(c.warn)),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      context.l10n.historyNeedsAttention(
                        serviceHistoryLabel(context.l10n, log.serviceKey),
                      ),
                      style: AppTypography.label(c.ink),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      (context.l10n.localeName == 'en'
                              ? log.conflictMessage
                              : null) ??
                          context.l10n.historyNeedsConfirmation,
                      style: AppTypography.small(c.muted),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          if (isConflict409 && onConfirm != null) ...[
            AppButton(
              label: context.l10n.commonYesIsRight(kmLabel),
              variant: AppButtonVariant.secondary,
              onPressed: onConfirm,
            ),
            const SizedBox(height: 8),
          ],
          Row(
            children: [
              if (onChange != null)
                Expanded(
                  child: AppButton(
                    label: context.l10n.historyChangeReading,
                    onPressed: onChange,
                  ),
                ),
              if (onChange != null && onDiscard != null)
                const SizedBox(width: 8),
              if (onDiscard != null)
                TextButton(
                  onPressed: onDiscard,
                  child: Text(
                    context.l10n.historyDiscard,
                    style: AppTypography.label(c.overdue),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
