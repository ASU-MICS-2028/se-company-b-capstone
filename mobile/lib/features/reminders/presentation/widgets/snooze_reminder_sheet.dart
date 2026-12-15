import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../core/widgets/design_system.dart';
import '../../../../l10n/formatters.dart';
import '../../../../l10n/l10n.dart';

/// E5 · Snooze a reminder bottom sheet (Figma `52:428`, D-005 max 30 days).
class SnoozeReminderSheet extends StatefulWidget {
  const SnoozeReminderSheet({super.key, required this.onConfirm, this.now});

  final Future<String?> Function(DateTime until) onConfirm;
  final DateTime? now;

  @override
  State<SnoozeReminderSheet> createState() => _SnoozeReminderSheetState();
}

class _SnoozeReminderSheetState extends State<SnoozeReminderSheet> {
  int _selectedDays = 7;
  bool _submitting = false;
  String? _error;
  int _shakeTrigger = 0;

  DateTime get _today {
    final ref = widget.now ?? DateTime.now();
    return DateTime(ref.year, ref.month, ref.day);
  }

  DateTime _dateForDays(int days) => _today.add(Duration(days: days));

  Future<void> _submit() async {
    if (_submitting) return;
    setState(() {
      _submitting = true;
      _error = null;
    });
    final target = _dateForDays(_selectedDays);
    final error = await widget.onConfirm(target);
    if (!mounted) return;
    if (error != null) {
      setState(() {
        _submitting = false;
        _error = error;
        _shakeTrigger++;
      });
    } else {
      Navigator.of(context).pop(target);
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final bottomInset =
        MediaQuery.viewInsetsOf(context).bottom +
        MediaQuery.viewPaddingOf(context).bottom;

    final presets = <(String, int)>[
      (context.l10n.snoozeOneWeek, 7),
      (context.l10n.snoozeTwoWeeks, 14),
      (context.l10n.snoozeOneMonth, 30),
    ];

    return Container(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.sizeOf(context).height * 0.9,
      ),
      decoration: BoxDecoration(
        color: c.surface,
        borderRadius: const BorderRadius.vertical(
          top: Radius.circular(AppRadii.navPill),
        ),
        boxShadow: AppShadows.float,
      ),
      padding: EdgeInsets.fromLTRB(
        AppSpacing.xl,
        AppSpacing.md,
        AppSpacing.xl,
        AppSpacing.xl + bottomInset,
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: c.line,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            Text(
              context.l10n.snoozeTitle,
              style: AppTypography.label(c.ink).copyWith(fontSize: 18),
            ),
            const SizedBox(height: AppSpacing.xs),
            Text(context.l10n.snoozeBody, style: AppTypography.small(c.muted)),
            if (_error != null) ...[
              const SizedBox(height: AppSpacing.md),
              AppBanner(type: AppBannerType.error, message: _error!),
            ],
            const SizedBox(height: AppSpacing.md),
            for (final preset in presets) ...[
              AppOptionTile(
                label: preset.$1,
                hint: context.l10n.snoozeUntil(
                  formatDisplayDate(
                    Localizations.localeOf(context),
                    _dateForDays(preset.$2),
                  ),
                ),
                selected: _selectedDays == preset.$2,
                onTap: () {
                  HapticFeedback.selectionClick();
                  setState(() => _selectedDays = preset.$2);
                },
              ),
              const SizedBox(height: AppSpacing.md),
            ],
            AppButton(
              label: context.l10n.reminderSnooze,
              isLoading: _submitting,
              shakeTrigger: _shakeTrigger,
              onPressed: _submit,
            ),
          ],
        ),
      ),
    );
  }
}
