import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/router/app_router.dart';
import '../../../../core/result/result.dart';
import '../../../../core/widgets/design_system.dart';
import '../../../service_logs/domain/validators/service_log_validator.dart';
import '../../../service_logs/presentation/pages/log_service_page.dart';
import '../../domain/entities/reminder_entity.dart';
import '../cubit/reminders_cubit.dart';
import '../cubit/reminders_state.dart';
import '../widgets/report_minder_code_sheet.dart';
import '../widgets/update_odometer_sheet.dart';
import 'reminder_detail_page.dart';
import '../../../../l10n/formatters.dart';

/// Route arguments for standalone [RemindersPage] (`/vehicles/:id/reminders`).
class RemindersRouteArgs {
  const RemindersRouteArgs({
    required this.vehicleTitle,
    this.isMinderVehicle = false,
    this.isManualVehicle = false,
    this.handbookConfirmed = true,
    this.latestOdometerKm,
    this.latestOdometerDate,
  });

  final String vehicleTitle;
  final bool isMinderVehicle;
  final bool isManualVehicle;
  final bool handbookConfirmed;
  final int? latestOdometerKm;
  final DateTime? latestOdometerDate;
}

/// E1 · Reminders, E3 · Odometer out of date, E4 · No verified schedule,
/// & E7 · Honda CR-V Maintenance Minder standalone page.
class RemindersPage extends StatelessWidget {
  const RemindersPage({
    super.key,
    required this.vehicleId,
    required this.args,
  });

  final int vehicleId;
  final RemindersRouteArgs args;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final subtitleParts = <String>[
      args.vehicleTitle,
      if (args.latestOdometerKm != null)
        '${ServiceLogValidator.formatKm(args.latestOdometerKm!)} km',
    ];

    return Scaffold(
      backgroundColor: c.stage,
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.xl,
            AppSpacing.md,
            AppSpacing.xl,
            AppSpacing.xxl,
          ),
          children: [
            Row(
              children: [
                Semantics(
                  button: true,
                  label: 'Back',
                  child: Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: c.surface,
                      shape: BoxShape.circle,
                      boxShadow: AppShadows.card,
                    ),
                    child: Material(
                      color: Colors.transparent,
                      shape: const CircleBorder(),
                      child: InkWell(
                        onTap: () {
                          if (context.canPop()) context.pop();
                        },
                        customBorder: const CircleBorder(),
                        child: Icon(
                          Icons.chevron_left_rounded,
                          size: 24,
                          color: c.ink,
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Reminders',
                        style: AppTypography.label(c.ink).copyWith(fontSize: 18),
                      ),
                      if (subtitleParts.isNotEmpty)
                        Text(
                          subtitleParts.join(' · '),
                          style: AppTypography.caption(c.muted),
                        ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.base),
            RemindersSectionView(
              vehicleId: vehicleId,
              vehicleTitle: args.vehicleTitle,
              isMinderVehicle: args.isMinderVehicle,
              isManualVehicle: args.isManualVehicle,
              handbookConfirmed: args.handbookConfirmed,
              latestOdometerKm: args.latestOdometerKm,
              latestOdometerDate: args.latestOdometerDate,
              onFindMechanic: () => context.go(AppRoutes.mechanics),
              onLogService: () async {
                final result = await context.push<LogServiceResult>(
                  AppRoutes.logServicePath(vehicleId),
                  extra: LogServiceRouteArgs(
                    vehicleTitle: args.vehicleTitle,
                    latestOdometerKm: args.latestOdometerKm,
                    latestOdometerDate: args.latestOdometerDate,
                  ),
                );
                if (result != null && context.mounted) {
                  await context.read<RemindersCubit>().refresh();
                  if (context.mounted) {
                    showAppSnackbar(context, result.snackbarMessage);
                  }
                }
              },
            ),
          ],
        ),
      ),
    );
  }
}

/// Reusable Section E reminders body embedded in [RemindersPage] and Car Details → Reminders.
class RemindersSectionView extends StatefulWidget {
  const RemindersSectionView({
    super.key,
    required this.vehicleId,
    required this.vehicleTitle,
    required this.onFindMechanic,
    required this.onLogService,
    this.isMinderVehicle = false,
    this.isManualVehicle = false,
    this.handbookConfirmed = true,
    this.latestOdometerKm,
    this.latestOdometerDate,
    this.onConfirmManual,
    this.onDataChanged,
  });

  final int vehicleId;
  final String vehicleTitle;
  final bool isMinderVehicle;
  final bool isManualVehicle;
  final bool handbookConfirmed;
  final int? latestOdometerKm;
  final DateTime? latestOdometerDate;
  final VoidCallback onFindMechanic;
  final VoidCallback onLogService;
  final VoidCallback? onConfirmManual;
  final VoidCallback? onDataChanged;

  @override
  State<RemindersSectionView> createState() => _RemindersSectionViewState();
}

class _RemindersSectionViewState extends State<RemindersSectionView> {
  bool _fineExpanded = false;
  bool _whatCanIDoExpanded = false;

  Future<void> _openReminderDetail(
    ReminderEntity reminder,
    DateTime? evaluatedOn, {
    bool expandWhy = false,
  }) async {
    final cubit = context.read<RemindersCubit>();
    final changed = await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(
        builder: (_) => BlocProvider<RemindersCubit>.value(
          value: cubit,
          child: ReminderDetailPage(
            vehicleId: widget.vehicleId,
            vehicleTitle: widget.vehicleTitle,
            reminder: reminder,
            evaluatedOn: evaluatedOn,
            latestOdometerKm: widget.latestOdometerKm,
            latestOdometerDate: widget.latestOdometerDate,
            initialWhyExpanded: expandWhy,
          ),
        ),
      ),
    );
    if (changed == true && mounted) {
      await cubit.refresh();
      widget.onDataChanged?.call();
    }
  }

  Future<void> _openUpdateOdometerSheet() async {
    final cubit = context.read<RemindersCubit>();
    final result = await showModalBottomSheet<UpdateOdometerResult>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder: (_) => UpdateOdometerSheet(
        latestOdometerKm: widget.latestOdometerKm,
        latestOdometerDate: widget.latestOdometerDate,
        onSave: ({
          required int odometerKm,
          required bool confirmLower,
          required bool confirmJump,
        }) => cubit.updateOdometer(
          odometerKm: odometerKm,
          confirmLower: confirmLower,
          confirmJump: confirmJump,
        ),
      ),
    );
    if (result != null && mounted) {
      widget.onDataChanged?.call();
      showAppSnackbar(
        context,
        result.savedOffline
            ? "Saved on your phone. It'll sync when you're back online."
            : 'Odometer saved. Reminders updated.',
      );
    }
  }

  Future<void> _openReportCodeSheet() async {
    final cubit = context.read<RemindersCubit>();
    final code = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder: (_) => ReportMinderCodeSheet(
        onReport: (selectedCode) async {
          final res = await cubit.reportMinderCode(selectedCode);
          switch (res) {
            case Success():
              return null;
            case Err(:final failure):
              return failure.message;
          }
        },
      ),
    );
    if (code != null && mounted) {
      widget.onDataChanged?.call();
      showAppSnackbar(context, 'Dashboard code $code reported.');
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;

    return BlocBuilder<RemindersCubit, RemindersState>(
      builder: (context, state) {
        if (state.status == RemindersStatus.loading &&
            state.vehicleReminders == null) {
          return const Column(
            children: [
              AppSkeletonBlock(height: 112, radius: AppRadii.banner),
              SizedBox(height: AppSpacing.md),
              AppSkeletonBlock(height: 76, radius: AppRadii.banner),
            ],
          );
        }

        if (state.status == RemindersStatus.error &&
            state.vehicleReminders == null) {
          return AppBanner(
            type: AppBannerType.error,
            message: state.errorMessage ?? 'Could not load reminders.',
            actionLabel: 'Retry',
            onAction: () => context.read<RemindersCubit>().loadReminders(
              widget.vehicleId,
              isMinderVehicle: widget.isMinderVehicle,
            ),
          );
        }

        final vehicleReminders = state.vehicleReminders;
        if (vehicleReminders == null) {
          return const SizedBox.shrink();
        }

        // E4 · No verified schedule (vehicle-level `schedule == unknown`)
        if (!vehicleReminders.isScheduleSupported) {
          final needsManualConfirm =
              !widget.isManualVehicle && !widget.handbookConfirmed;
          return _buildNoVerifiedSchedule(
            context,
            needsManualConfirm: needsManualConfirm,
          );
        }

        final reminders = vehicleReminders.reminders;
        final overdue = reminders.where((r) => r.isOverdue).toList();
        final comingUp = reminders
            .where((r) => r.isApproaching || r.isUnknown)
            .toList();
        final upToDate = reminders.where((r) => r.isUpToDate).toList();

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // E7 · Honda CR-V Maintenance Minder card
            if (widget.isMinderVehicle) ...[
              _MinderHeroCard(
                activePrompts: state.activeMinderPrompts,
                onReportCode: _openReportCodeSheet,
                onClearPrompt: (prompt) async {
                  HapticFeedback.lightImpact();
                  await context.read<RemindersCubit>().clearMinderPrompt(
                    prompt.id,
                  );
                  widget.onDataChanged?.call();
                },
              ),
              const SizedBox(height: 14),
            ],

            // E3 · Odometer out of date (> 30 days)
            if (vehicleReminders.hasStaleOdometer) ...[
              AppBanner(
                type: AppBannerType.warning,
                message: 'Your odometer reading is over 30 days old.',
              ),
              const SizedBox(height: AppSpacing.md),
              AppButton(
                label: 'Update odometer',
                onPressed: _openUpdateOdometerSheet,
              ),
              const SizedBox(height: AppSpacing.base),
            ],

            // E1 · Headline
            if (overdue.isNotEmpty) ...[
              Text(
                overdue.length == 1
                    ? '1 thing needs doing'
                    : '${overdue.length} things need doing',
                style: AppTypography.display(c.ink),
              ),
              const SizedBox(height: 14),
              _LeadOverdueFocusCard(
                reminder: overdue.first,
                onFindMechanic: widget.onFindMechanic,
                onWhyDue: () => _openReminderDetail(
                  overdue.first,
                  vehicleReminders.evaluatedOn,
                  expandWhy: true,
                ),
                onMarkDone: widget.onLogService,
                onTap: () => _openReminderDetail(
                  overdue.first,
                  vehicleReminders.evaluatedOn,
                ),
              ),
              const SizedBox(height: 14),
              for (final extra in overdue.skip(1)) ...[
                AppReminderRow(
                  title: extra.label,
                  statusLine: _rowSubtitle(extra),
                  status: toChipStatus(extra.state),
                  onTap: () => _openReminderDetail(
                    extra,
                    vehicleReminders.evaluatedOn,
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
              ],
            ] else if (comingUp.isEmpty && upToDate.isNotEmpty) ...[
              Text('All up to date', style: AppTypography.display(c.ink)),
              const SizedBox(height: 14),
            ],

            // Coming up (Approaching + rule-level Unknown)
            if (comingUp.isNotEmpty) ...[
              Text('Coming up', style: AppTypography.label(c.muted)),
              const SizedBox(height: AppSpacing.sm),
              for (final item in comingUp) ...[
                AppReminderRow(
                  title: item.label,
                  statusLine: _rowSubtitle(item),
                  status: toChipStatus(item.state),
                  onTap: () => _openReminderDetail(
                    item,
                    vehicleReminders.evaluatedOn,
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
              ],
            ],

            // Folded "N more are fine" card for Up to date items (E1)
            if (upToDate.isNotEmpty) ...[
              _UpToDateFoldedCard(
                items: upToDate,
                expanded: _fineExpanded,
                onToggle: () {
                  HapticFeedback.selectionClick();
                  setState(() => _fineExpanded = !_fineExpanded);
                },
                onSelect: (item) => _openReminderDetail(
                  item,
                  vehicleReminders.evaluatedOn,
                ),
              ),
              const SizedBox(height: AppSpacing.base),
            ],

            // Secondary utility row: Log a service & Update odometer
            if (!vehicleReminders.hasStaleOdometer) ...[
              AppButton(
                label: 'Log a service',
                onPressed: widget.onLogService,
              ),
              const SizedBox(height: AppSpacing.xs),
              Center(
                child: TextButton(
                  onPressed: _openUpdateOdometerSheet,
                  child: Text(
                    'Update odometer',
                    style: AppTypography.label(c.accent),
                  ),
                ),
              ),
            ] else ...[
              AppButton(
                label: 'Log a service',
                variant: AppButtonVariant.secondary,
                onPressed: widget.onLogService,
              ),
            ],
          ],
        );
      },
    );
  }

  /// E4 · Reminders, no verified schedule (Figma `52:394`).
  Widget _buildNoVerifiedSchedule(
    BuildContext context, {
    required bool needsManualConfirm,
  }) {
    final c = context.colors;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 16),
          decoration: BoxDecoration(
            color: c.surface,
            borderRadius: BorderRadius.circular(AppRadii.banner),
            boxShadow: AppShadows.card,
          ),
          child: Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: c.stage,
                  shape: BoxShape.circle,
                ),
                alignment: Alignment.center,
                child: Text(
                  '?',
                  style: AppTypography.label(c.muted).copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      needsManualConfirm
                          ? 'Reminders limited'
                          : 'Schedule unknown',
                      style: AppTypography.label(c.ink),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      needsManualConfirm
                          ? "Confirm your details match your owner's manual to turn on reminders."
                          : 'No verified schedule for this car.',
                      style: AppTypography.caption(c.muted),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(
            color: c.surface,
            borderRadius: BorderRadius.circular(AppRadii.banner),
            boxShadow: AppShadows.card,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              InkWell(
                onTap: () {
                  HapticFeedback.selectionClick();
                  setState(() => _whatCanIDoExpanded = !_whatCanIDoExpanded);
                },
                borderRadius: BorderRadius.circular(AppRadii.sm),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(minHeight: 44),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          'What can I do?',
                          style: AppTypography.label(c.ink),
                        ),
                      ),
                      Icon(
                        _whatCanIDoExpanded
                            ? Icons.keyboard_arrow_up_rounded
                            : Icons.keyboard_arrow_down_rounded,
                        size: 20,
                        color: c.muted,
                      ),
                    ],
                  ),
                ),
              ),
              if (_whatCanIDoExpanded) ...[
                const SizedBox(height: 6),
                Text(
                  needsManualConfirm
                      ? "Check your owner's manual and confirm your car details to unlock verified reminders. You can still log services and find mechanics Nkenten has assessed."
                      : "We don't guess intervals when we don't have a verified schedule for your car. Check your owner's manual, keep logging services here, or ask a mechanic Nkenten has assessed.",
                  style: AppTypography.small(c.muted),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 14),
        if (needsManualConfirm && widget.onConfirmManual != null)
          AppButton(
            label: "Confirm owner's manual",
            variant: AppButtonVariant.secondary,
            onPressed: widget.onConfirmManual,
          )
        else
          AppButton(
            label: 'Find a mechanic',
            onPressed: widget.onFindMechanic,
          ),
        const SizedBox(height: AppSpacing.md),
        AppButton(
          label: 'Log a service',
          variant: AppButtonVariant.secondary,
          onPressed: widget.onLogService,
        ),
      ],
    );
  }

  String _rowSubtitle(ReminderEntity item) {
    if (item.isSnoozed) {
      return '${item.stateLabel} · snoozed until ${formatShortDate(Localizations.localeOf(context), item.snoozedUntil!)}';
    }
    if (item.isUnknown) {
      if (item.odometerStale) {
        return '${item.stateLabel} · update odometer';
      }
      return item.explanation.isNotEmpty
          ? '${item.stateLabel} · ${item.explanation}'
          : item.stateLabel;
    }
    if (item.dueDate != null) {
      return '${item.stateLabel} · due by ${formatDisplayDate(Localizations.localeOf(context), item.dueDate!)}';
    }
    if (item.dueOdometerKm != null) {
      return '${item.stateLabel} · due at ${ServiceLogValidator.formatKm(item.dueOdometerKm!)} km';
    }
    return item.stateLabel;
  }
}

class _LeadOverdueFocusCard extends StatelessWidget {
  const _LeadOverdueFocusCard({
    required this.reminder,
    required this.onFindMechanic,
    required this.onWhyDue,
    required this.onMarkDone,
    required this.onTap,
  });

  final ReminderEntity reminder;
  final VoidCallback onFindMechanic;
  final VoidCallback onWhyDue;
  final VoidCallback onMarkDone;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Material(
      color: c.surface,
      borderRadius: BorderRadius.circular(22),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(22),
        child: Ink(
          width: double.infinity,
          padding: const EdgeInsets.fromLTRB(18, 18, 18, 16),
          decoration: BoxDecoration(
            color: c.surface,
            borderRadius: BorderRadius.circular(22),
            boxShadow: AppShadows.card,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: c.overdueTint,
                      shape: BoxShape.circle,
                    ),
                    alignment: Alignment.center,
                    child: Text(
                      '!!',
                      style: AppTypography.label(c.overdue).copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          reminder.label,
                          style: AppTypography.label(c.ink).copyWith(
                            fontSize: 18,
                          ),
                        ),
                        const SizedBox(height: 4),
                        AppStatusChip(
                          status: ReminderStatus.overdue,
                          labelOverride: reminder.stateLabel,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              if (reminder.hasMechanicSearch) ...[
                const SizedBox(height: 12),
                AppButton(
                  label: 'Find a mechanic',
                  onPressed: onFindMechanic,
                ),
              ],
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: InkWell(
                      onTap: onWhyDue,
                      borderRadius: BorderRadius.circular(AppRadii.sm),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 6),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.info_outline_rounded,
                              size: 18,
                              color: c.muted,
                            ),
                            const SizedBox(width: 6),
                            Flexible(
                              child: Text(
                                'Why is this due?',
                                style: AppTypography.small(c.muted),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  TextButton(
                    onPressed: onMarkDone,
                    child: Text(
                      'Mark as done',
                      style: AppTypography.label(c.accent),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _UpToDateFoldedCard extends StatelessWidget {
  const _UpToDateFoldedCard({
    required this.items,
    required this.expanded,
    required this.onToggle,
    required this.onSelect,
  });

  final List<ReminderEntity> items;
  final bool expanded;
  final VoidCallback onToggle;
  final ValueChanged<ReminderEntity> onSelect;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final names = items.map((e) => e.label).join(', ');
    final heading = items.length == 1
        ? '1 is up to date'
        : '${items.length} more are fine';

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        color: c.surface,
        borderRadius: BorderRadius.circular(AppRadii.banner),
        boxShadow: AppShadows.card,
      ),
      child: Column(
        children: [
          InkWell(
            onTap: onToggle,
            borderRadius: BorderRadius.circular(AppRadii.sm),
            child: Row(
              children: [
                Container(
                  width: 32,
                  height: 32,
                  decoration: BoxDecoration(
                    color: c.okTint,
                    shape: BoxShape.circle,
                  ),
                  alignment: Alignment.center,
                  child: Icon(Icons.check_rounded, size: 16, color: c.ok),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(heading, style: AppTypography.label(c.ink)),
                      const SizedBox(height: 2),
                      Text(
                        names,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTypography.small(c.muted),
                      ),
                    ],
                  ),
                ),
                Icon(
                  expanded
                      ? Icons.keyboard_arrow_up_rounded
                      : Icons.keyboard_arrow_down_rounded,
                  size: 20,
                  color: c.muted,
                ),
              ],
            ),
          ),
          if (expanded) ...[
            const SizedBox(height: 12),
            for (final item in items) ...[
              AppReminderRow(
                title: item.label,
                statusLine: item.dueDate != null
                    ? '${item.stateLabel} · due by ${formatDisplayDate(Localizations.localeOf(context), item.dueDate!)}'
                    : item.stateLabel,
                status: ReminderStatus.upToDate,
                onTap: () => onSelect(item),
              ),
              const SizedBox(height: 8),
            ],
          ],
        ],
      ),
    );
  }
}

/// E7 · Honda CR-V Maintenance Minder card (Figma `52:481`).
class _MinderHeroCard extends StatelessWidget {
  const _MinderHeroCard({
    required this.activePrompts,
    required this.onReportCode,
    required this.onClearPrompt,
  });

  final List<MinderPromptEntity> activePrompts;
  final VoidCallback onReportCode;
  final ValueChanged<MinderPromptEntity> onClearPrompt;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: c.surface,
        borderRadius: BorderRadius.circular(AppRadii.banner),
        boxShadow: AppShadows.card,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: c.stage,
                  shape: BoxShape.circle,
                ),
                alignment: Alignment.center,
                child: Icon(
                  Icons.speed_rounded,
                  size: 20,
                  color: c.accent,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Your dashboard comes first',
                      style: AppTypography.label(c.ink),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Your dashboard may ask for a service sooner.',
                      style: AppTypography.caption(c.muted),
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (activePrompts.isNotEmpty) ...[
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 6,
              children: [
                for (final prompt in activePrompts)
                  InputChip(
                    label: Text(
                      'Code ${prompt.code}',
                      style: AppTypography.captionBold(c.overdue),
                    ),
                    backgroundColor: c.overdueTint,
                    deleteIcon: Icon(
                      Icons.close_rounded,
                      size: 16,
                      color: c.overdue,
                    ),
                    onDeleted: () => onClearPrompt(prompt),
                  ),
              ],
            ),
          ],
          const SizedBox(height: 12),
          AppButton(
            label: 'Report a dashboard code',
            variant: AppButtonVariant.secondary,
            onPressed: onReportCode,
          ),
        ],
      ),
    );
  }
}
