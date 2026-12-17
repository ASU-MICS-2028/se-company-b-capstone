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
import '../../../../l10n/enum_labels.dart';
import '../../../../l10n/failure_messages.dart';
import '../../../../l10n/l10n.dart';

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
  const RemindersPage({super.key, required this.vehicleId, required this.args});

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
                  label: context.l10n.commonBack,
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
                        context.l10n.vehicleTabReminders,
                        style: AppTypography.label(
                          c.ink,
                        ).copyWith(fontSize: 18),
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
        onSave:
            ({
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
            ? context.l10n.commonSavedOffline
            : context.l10n.remindersOdometerSaved,
      );
    }
  }

  Future<void> _openReportCodeSheet() async {
    final cubit = context.read<RemindersCubit>();
    final l10n = context.l10n;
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
              return failureMessage(l10n, failure);
          }
        },
      ),
    );
    if (code != null && mounted) {
      widget.onDataChanged?.call();
      showAppSnackbar(context, context.l10n.remindersCodeReported(code));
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
            message: state.error == null
                ? context.l10n.remindersLoadError
                : failureMessage(context.l10n, state.error!),
            actionLabel: context.l10n.commonRetry,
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
                message: context.l10n.remindersOdometerStale,
              ),
              const SizedBox(height: AppSpacing.md),
              AppButton(
                label: context.l10n.remindersUpdateOdometer,
                onPressed: _openUpdateOdometerSheet,
              ),
              const SizedBox(height: AppSpacing.base),
            ],

            // E1 · Headline
            if (overdue.isNotEmpty) ...[
              Text(
                context.l10n.remindersThingsNeedDoing(overdue.length),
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
                  title: reminderLabel(context.l10n, extra),
                  statusLine: _rowSubtitle(extra),
                  status: toChipStatus(extra.state),
                  onTap: () =>
                      _openReminderDetail(extra, vehicleReminders.evaluatedOn),
                ),
                const SizedBox(height: AppSpacing.md),
              ],
            ] else if (comingUp.isEmpty && upToDate.isNotEmpty) ...[
              Text(
                context.l10n.remindersAllUpToDate,
                style: AppTypography.display(c.ink),
              ),
              const SizedBox(height: 14),
            ],

            // Coming up (Approaching + rule-level Unknown)
            if (comingUp.isNotEmpty) ...[
              Text(
                context.l10n.remindersComingUp,
                style: AppTypography.label(c.muted),
              ),
              const SizedBox(height: AppSpacing.sm),
              for (final item in comingUp) ...[
                AppReminderRow(
                  title: reminderLabel(context.l10n, item),
                  statusLine: _rowSubtitle(item),
                  status: toChipStatus(item.state),
                  onTap: () =>
                      _openReminderDetail(item, vehicleReminders.evaluatedOn),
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
                onSelect: (item) =>
                    _openReminderDetail(item, vehicleReminders.evaluatedOn),
              ),
              const SizedBox(height: AppSpacing.base),
            ],

            // Secondary utility row: Log a service & Update odometer
            if (!vehicleReminders.hasStaleOdometer) ...[
              AppButton(
                label: context.l10n.logAService,
                onPressed: widget.onLogService,
              ),
              const SizedBox(height: AppSpacing.xs),
              Center(
                child: TextButton(
                  onPressed: _openUpdateOdometerSheet,
                  child: Text(
                    context.l10n.remindersUpdateOdometer,
                    style: AppTypography.label(c.accent),
                  ),
                ),
              ),
            ] else ...[
              AppButton(
                label: context.l10n.logAService,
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
                  style: AppTypography.label(
                    c.muted,
                  ).copyWith(fontWeight: FontWeight.w700),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      needsManualConfirm
                          ? context.l10n.vehicleRemindersLimited
                          : context.l10n.statusScheduleUnknown,
                      style: AppTypography.label(c.ink),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      needsManualConfirm
                          ? context.l10n.addConfirmManual
                          : context.l10n.remindersNoVerifiedSchedule,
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
                          context.l10n.remindersWhatCanIDo,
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
                      ? context.l10n.remindersConfirmToUnlock
                      : context.l10n.remindersNoGuessing,
                  style: AppTypography.small(c.muted),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 14),
        if (needsManualConfirm && widget.onConfirmManual != null)
          AppButton(
            label: context.l10n.vehicleConfirmManualButton,
            variant: AppButtonVariant.secondary,
            onPressed: widget.onConfirmManual,
          )
        else
          AppButton(
            label: context.l10n.findAMechanic,
            onPressed: widget.onFindMechanic,
          ),
        const SizedBox(height: AppSpacing.md),
        AppButton(
          label: context.l10n.logAService,
          variant: AppButtonVariant.secondary,
          onPressed: widget.onLogService,
        ),
      ],
    );
  }

  String _rowSubtitle(ReminderEntity item) {
    final l10n = context.l10n;
    final locale = Localizations.localeOf(context);
    final state = reminderStateText(l10n, item);
    if (item.isSnoozed) {
      return l10n.remindersRowSnoozed(
        state,
        formatShortDate(locale, item.snoozedUntil!),
      );
    }
    if (item.isUnknown) {
      if (item.odometerStale) {
        return l10n.remindersRowUpdateOdometer(state);
      }
      return item.explanation.isNotEmpty
          ? '$state · ${item.explanation}'
          : state;
    }
    if (item.dueDate != null) {
      return l10n.remindersRowDueBy(
        state,
        formatDisplayDate(locale, item.dueDate!),
      );
    }
    if (item.dueOdometerKm != null) {
      return l10n.remindersRowDueAt(
        state,
        ServiceLogValidator.formatKm(item.dueOdometerKm!),
      );
    }
    return state;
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
                      style: AppTypography.label(
                        c.overdue,
                      ).copyWith(fontWeight: FontWeight.w700),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          reminderLabel(context.l10n, reminder),
                          style: AppTypography.label(
                            c.ink,
                          ).copyWith(fontSize: 18),
                        ),
                        const SizedBox(height: 4),
                        AppStatusChip(
                          status: ReminderStatus.overdue,
                          labelOverride: reminderStateText(
                            context.l10n,
                            reminder,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              if (reminder.hasMechanicSearch) ...[
                const SizedBox(height: 12),
                AppButton(
                  label: context.l10n.findAMechanic,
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
                        // 12 + 20 + 12 = a 44 dp tap target (NFR-04).
                        padding: const EdgeInsets.symmetric(vertical: 12),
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
                                context.l10n.reminderWhyDue,
                                style: AppTypography.small(c.muted),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  // Flexible so longer translations wrap instead of
                  // pushing the row past a narrow phone's edge.
                  Flexible(
                    child: TextButton(
                      onPressed: onMarkDone,
                      child: Text(
                        context.l10n.reminderMarkDone,
                        textAlign: TextAlign.end,
                        style: AppTypography.label(c.accent),
                      ),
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
    final names = items.map((e) => reminderLabel(context.l10n, e)).join(', ');
    final heading = context.l10n.remindersUpToDateHeading(items.length);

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
            // At least a 44 dp tap target (NFR-04).
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 44),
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
          ),
          if (expanded) ...[
            const SizedBox(height: 12),
            for (final item in items) ...[
              AppReminderRow(
                title: reminderLabel(context.l10n, item),
                statusLine: item.dueDate != null
                    ? context.l10n.remindersRowDueBy(
                        reminderStateText(context.l10n, item),
                        formatDisplayDate(
                          Localizations.localeOf(context),
                          item.dueDate!,
                        ),
                      )
                    : reminderStateText(context.l10n, item),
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
                child: Icon(Icons.speed_rounded, size: 20, color: c.accent),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      context.l10n.remindersDashboardFirst,
                      style: AppTypography.label(c.ink),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      context.l10n.remindersDashboardSooner,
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
                      context.l10n.remindersCode(prompt.code),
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
            label: context.l10n.remindersReportCode,
            variant: AppButtonVariant.secondary,
            onPressed: onReportCode,
          ),
        ],
      ),
    );
  }
}
