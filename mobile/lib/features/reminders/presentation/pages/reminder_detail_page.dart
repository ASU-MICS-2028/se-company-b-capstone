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
import '../widgets/snooze_reminder_sheet.dart';
import '../../../../l10n/formatters.dart';
import '../../../../l10n/enum_labels.dart';
import '../../../../l10n/failure_messages.dart';
import '../../../../l10n/l10n.dart';

/// Maps a [ReminderStateKind] to the shared accessible [ReminderStatus] chip token.
ReminderStatus toChipStatus(ReminderStateKind kind) {
  return switch (kind) {
    ReminderStateKind.overdue => ReminderStatus.overdue,
    ReminderStateKind.approaching => ReminderStatus.approaching,
    ReminderStateKind.ok => ReminderStatus.upToDate,
    ReminderStateKind.unknown => ReminderStatus.scheduleUnknown,
  };
}

/// E2 · Reminder detail, E2w · Why is this due? (open), E5d · Snoozed reminder,
/// & E5x · Overdue, can't snooze (Figma `52:321`, `182:2271`, `133:802`, `133:836`).
class ReminderDetailPage extends StatefulWidget {
  const ReminderDetailPage({
    super.key,
    required this.vehicleId,
    required this.vehicleTitle,
    required this.reminder,
    this.evaluatedOn,
    this.latestOdometerKm,
    this.latestOdometerDate,
    this.initialWhyExpanded = false,
  });

  final int vehicleId;
  final String vehicleTitle;
  final ReminderEntity reminder;
  final DateTime? evaluatedOn;
  final int? latestOdometerKm;
  final DateTime? latestOdometerDate;
  final bool initialWhyExpanded;

  @override
  State<ReminderDetailPage> createState() => _ReminderDetailPageState();
}

class _ReminderDetailPageState extends State<ReminderDetailPage> {
  late ReminderEntity _reminder;
  late bool _whyExpanded;
  bool _hasChanges = false;

  @override
  void initState() {
    super.initState();
    _reminder = widget.reminder;
    _whyExpanded = widget.initialWhyExpanded;
  }

  void _goBack() {
    if (context.canPop()) {
      context.pop(_hasChanges);
    }
  }

  Future<void> _openSnoozeSheet() async {
    if (!_reminder.canSnooze) return;
    final cubit = context.read<RemindersCubit>();
    final l10n = context.l10n;
    final until = await showModalBottomSheet<DateTime>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder: (_) => SnoozeReminderSheet(
        now: cubit.currentTime,
        onConfirm: (targetDate) async {
          final res = await cubit.snoozeReminder(_reminder, targetDate);
          switch (res) {
            case Success(:final value):
              if (mounted) {
                setState(() {
                  _reminder = value;
                  _hasChanges = true;
                });
              }
              return null;
            case Err(:final failure):
              return failureMessage(l10n, failure);
          }
        },
      ),
    );

    if (until != null && mounted) {
      showAppSnackbar(
        context,
        context.l10n.reminderSnoozedUntil(
          formatShortDate(Localizations.localeOf(context), until),
        ),
      );
    }
  }

  Future<void> _markAsDone() async {
    final result = await context.push<LogServiceResult>(
      AppRoutes.logServicePath(widget.vehicleId),
      extra: LogServiceRouteArgs(
        vehicleTitle: widget.vehicleTitle,
        latestOdometerKm:
            _reminder.currentOdometerKm ?? widget.latestOdometerKm,
        latestOdometerDate: widget.latestOdometerDate,
      ),
    );
    if (result != null && mounted) {
      _hasChanges = true;
      await context.read<RemindersCubit>().refresh();
      if (mounted) {
        showAppSnackbar(context, result.snackbarMessage);
        if (context.canPop()) {
          context.pop(true);
        }
      }
    }
  }

  String _dueSummaryLine() {
    final parts = <String>[];
    if (_reminder.dueDate != null) {
      parts.add(
        formatDisplayDate(Localizations.localeOf(context), _reminder.dueDate!),
      );
    }
    if (_reminder.dueOdometerKm != null) {
      parts.add('${ServiceLogValidator.formatKm(_reminder.dueOdometerKm!)} km');
    }
    if (_reminder.isOverdue) {
      if (_reminder.trigger == ReminderTriggerKind.dashboard) {
        return _reminder.explanation;
      }
      if (parts.isNotEmpty) {
        return context.l10n.reminderDueNowParts(
          parts.join(context.l10n.commonOr),
        );
      }
      return _reminder.explanation.isNotEmpty
          ? _reminder.explanation
          : context.l10n.reminderDueNow;
    }
    if (parts.isNotEmpty) {
      return context.l10n.reminderDueBy(parts.join(context.l10n.commonOr));
    }
    return _reminder.explanation.isNotEmpty
        ? _reminder.explanation
        : reminderStateText(context.l10n, _reminder);
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final ratio = _reminder.progressRatio(evaluatedOn: widget.evaluatedOn);
    final chipStatus = toChipStatus(_reminder.state);

    final Color ringColor;
    final String centerText;
    switch (_reminder.state) {
      case ReminderStateKind.overdue:
        ringColor = c.overdue;
        centerText = ratio != null
            ? context.l10n.commonPercent((ratio * 100).round())
            : '!!';
      case ReminderStateKind.approaching:
        ringColor = c.accent;
        centerText = ratio != null
            ? context.l10n.commonPercent((ratio * 100).round())
            : '!';
      case ReminderStateKind.ok:
        ringColor = c.ok;
        centerText = ratio != null
            ? context.l10n.commonPercent((ratio * 100).round())
            : '✓';
      case ReminderStateKind.unknown:
        ringColor = c.line;
        centerText = '?';
    }

    return Scaffold(
      backgroundColor: c.stage,
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            return SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.xl,
                AppSpacing.md,
                AppSpacing.xl,
                AppSpacing.xl,
              ),
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  minHeight:
                      constraints.maxHeight - AppSpacing.md - AppSpacing.xl,
                ),
                child: IntrinsicHeight(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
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
                                  onTap: _goBack,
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
                                  reminderLabel(context.l10n, _reminder),
                                  style: AppTypography.label(c.ink),
                                ),
                                if (widget.vehicleTitle.isNotEmpty)
                                  Text(
                                    widget.vehicleTitle,
                                    style: AppTypography.caption(c.muted),
                                  ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      if (_reminder.isSnoozed) ...[
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 12,
                          ),
                          decoration: BoxDecoration(
                            color: c.stage,
                            borderRadius: BorderRadius.circular(AppRadii.lg),
                            border: Border.all(color: c.line),
                          ),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Icon(
                                Icons.info_outline_rounded,
                                size: 18,
                                color: c.muted,
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Text(
                                  context.l10n.reminderSnoozedBanner(
                                    formatShortDate(
                                      Localizations.localeOf(context),
                                      _reminder.snoozedUntil!,
                                    ),
                                  ),
                                  style: AppTypography.small(c.ink),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 14),
                      ],
                      // Progress summary card (E2 / E5x)
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 16,
                        ),
                        decoration: BoxDecoration(
                          color: c.surface,
                          borderRadius: BorderRadius.circular(AppRadii.banner),
                          boxShadow: AppShadows.card,
                        ),
                        child: Row(
                          children: [
                            SizedBox(
                              width: 64,
                              height: 64,
                              child: Stack(
                                alignment: Alignment.center,
                                children: [
                                  SizedBox.expand(
                                    child: CircularProgressIndicator(
                                      value: _reminder.isOverdue
                                          ? 1.0
                                          : (ratio?.clamp(0.0, 1.0) ?? 0.0),
                                      strokeWidth: 5,
                                      backgroundColor: c.line,
                                      color: ringColor,
                                      strokeCap: StrokeCap.round,
                                    ),
                                  ),
                                  Text(
                                    centerText,
                                    style: AppTypography.label(c.ink),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 14),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  AppStatusChip(
                                    status: chipStatus,
                                    labelOverride: reminderStateText(
                                      context.l10n,
                                      _reminder,
                                    ),
                                  ),
                                  const SizedBox(height: 6),
                                  Text(
                                    _dueSummaryLine(),
                                    style: AppTypography.small(c.ink),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 14),
                      // Expandable context.l10n.reminderWhyDue card (E2 / E2w)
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
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            InkWell(
                              key: const Key('why_due_expander'),
                              onTap: () {
                                HapticFeedback.selectionClick();
                                setState(() => _whyExpanded = !_whyExpanded);
                              },
                              borderRadius: BorderRadius.circular(AppRadii.sm),
                              child: ConstrainedBox(
                                constraints: const BoxConstraints(
                                  minHeight: 44,
                                ),
                                child: Row(
                                  children: [
                                    Expanded(
                                      child: Text(
                                        context.l10n.reminderWhyDue,
                                        style: AppTypography.label(c.ink),
                                      ),
                                    ),
                                    Icon(
                                      _whyExpanded
                                          ? Icons.keyboard_arrow_up_rounded
                                          : Icons.keyboard_arrow_down_rounded,
                                      size: 20,
                                      color: c.muted,
                                    ),
                                  ],
                                ),
                              ),
                            ),
                            if (_whyExpanded) ...[
                              const SizedBox(height: 6),
                              Text(
                                _reminder.explanation.isNotEmpty
                                    ? _reminder.explanation
                                    : context.l10n.reminderCalculatedFrom,
                                style: AppTypography.small(c.ink),
                              ),
                              if (_reminder.intervalKm != null ||
                                  _reminder.intervalMonths != null) ...[
                                const SizedBox(height: 8),
                                Text(
                                  _thresholdSummary(),
                                  style: AppTypography.caption(c.muted),
                                ),
                              ],
                              if (_reminder.lastService != null) ...[
                                const SizedBox(height: 4),
                                Text(
                                  _lastServiceSummary(),
                                  style: AppTypography.caption(c.muted),
                                ),
                              ],
                              for (final source in _reminder.sources) ...[
                                const SizedBox(height: 8),
                                Text(
                                  context.l10n.reminderSource(source.title),
                                  style: AppTypography.caption(c.muted),
                                ),
                              ],
                            ],
                          ],
                        ),
                      ),
                      const SizedBox(height: AppSpacing.lg),
                      const Spacer(),
                      // Only show context.l10n.findAMechanic when `search_service` is non-null!
                      if (_reminder.hasMechanicSearch) ...[
                        AppButton(
                          label: context.l10n.findAMechanic,
                          onPressed: () {
                            HapticFeedback.lightImpact();
                            context.go(AppRoutes.mechanics);
                          },
                        ),
                        const SizedBox(height: AppSpacing.xs),
                      ],
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          TextButton(
                            onPressed: _markAsDone,
                            child: Text(
                              context.l10n.reminderMarkDone,
                              style: AppTypography.label(c.accent),
                            ),
                          ),
                          if (_reminder.ruleId != null) ...[
                            const SizedBox(width: 24),
                            Opacity(
                              opacity: _reminder.canSnooze ? 1.0 : 0.4,
                              child: TextButton(
                                key: const Key('reminder_snooze_button'),
                                onPressed: _reminder.canSnooze
                                    ? _openSnoozeSheet
                                    : null,
                                child: Text(
                                  _reminder.isSnoozed
                                      ? context.l10n.reminderChangeSnooze
                                      : context.l10n.reminderSnooze,
                                  style: AppTypography.label(c.accent),
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                      if (_reminder.isOverdue) ...[
                        const SizedBox(height: 4),
                        Text(
                          context.l10n.reminderCannotSnoozeHelp,
                          textAlign: TextAlign.center,
                          style: AppTypography.caption(c.muted),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  String _thresholdSummary() {
    final parts = <String>[
      if (_reminder.intervalKm != null)
        context.l10n.reminderEveryKm(
          ServiceLogValidator.formatKm(_reminder.intervalKm!),
        ),
      if (_reminder.intervalMonths != null)
        context.l10n.reminderEveryMonths(_reminder.intervalMonths!),
    ];
    return context.l10n.reminderSchedule(parts.join(context.l10n.commonOr));
  }

  String _lastServiceSummary() {
    final last = _reminder.lastService!;
    final date = formatDisplayDate(
      Localizations.localeOf(context),
      last.serviceDate,
    );
    if (last.odometerKm != null) {
      return context.l10n.reminderLastServiceAt(
        date,
        ServiceLogValidator.formatKm(last.odometerKm!),
      );
    }
    return context.l10n.reminderLastService(date);
  }
}
