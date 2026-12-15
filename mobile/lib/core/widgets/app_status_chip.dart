import 'package:flutter/material.dart';

import '../theme/app_tokens.dart';
import '../theme/app_typography.dart';
import '../../l10n/l10n.dart';

/// Reminder status states matching Figma `7:948` (`Status chip`, node `8:1103`)
/// and the backend reminder rule spec (`state_label`).
enum ReminderStatus {
  overdue('!!'),
  approaching('!'),
  upToDate('✓'),
  scheduleUnknown('?');

  const ReminderStatus(this.symbol);

  final String symbol;

  String label(AppLocalizations l10n) => switch (this) {
    ReminderStatus.overdue => l10n.reminderStateOverdue,
    ReminderStatus.approaching => l10n.reminderStateApproaching,
    ReminderStatus.upToDate => l10n.reminderStateOk,
    ReminderStatus.scheduleUnknown => l10n.statusScheduleUnknown,
  };

  Color foreground(AutoCareColors c) => switch (this) {
    ReminderStatus.overdue => c.overdue,
    ReminderStatus.approaching => c.warn,
    ReminderStatus.upToDate => c.ok,
    ReminderStatus.scheduleUnknown => c.unknown,
  };

  Color tint(AutoCareColors c) => switch (this) {
    ReminderStatus.overdue => c.overdueTint,
    ReminderStatus.approaching => c.warnTint,
    ReminderStatus.upToDate => c.okTint,
    ReminderStatus.scheduleUnknown => c.unknownTint,
  };
}

/// Accessible status pill: always shows a bold symbol plus words, never colour alone (NFR-04).
class AppStatusChip extends StatelessWidget {
  const AppStatusChip({super.key, required this.status, this.labelOverride});

  final ReminderStatus status;
  final String? labelOverride;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final fg = status.foreground(c);
    final bg = status.tint(c);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(AppRadii.pill),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(status.symbol, style: AppTypography.captionBold(fg)),
          const SizedBox(width: 6),
          Text(
            labelOverride ?? status.label(context.l10n),
            style: AppTypography.caption(fg),
          ),
        ],
      ),
    );
  }
}
