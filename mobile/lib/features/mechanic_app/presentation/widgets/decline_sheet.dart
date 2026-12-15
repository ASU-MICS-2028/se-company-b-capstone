import 'package:flutter/material.dart';

import '../../../../core/theme/app_tokens.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/app_option_tile.dart';
import '../../../../l10n/l10n.dart';
import '../../domain/entities/job_request.dart';
import 'request_text.dart';

/// What the mechanic chose on M6. A null [DeclineChoice] means the sheet was
/// closed and nothing is declined; a null [reason] means "no reason given".
class DeclineChoice {
  const DeclineChoice(this.reason);

  final DeclineReason? reason;
}

/// M6 · Decline a request: an optional reason, never shown to the driver.
Future<DeclineChoice?> showDeclineSheet(BuildContext context) =>
    showModalBottomSheet<DeclineChoice>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      backgroundColor: context.colors.surface,
      builder: (_) => const _DeclineSheet(),
    );

class _DeclineSheet extends StatefulWidget {
  const _DeclineSheet();

  @override
  State<_DeclineSheet> createState() => _DeclineSheetState();
}

class _DeclineSheetState extends State<_DeclineSheet> {
  DeclineReason? _reason;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final l10n = context.l10n;
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.xl,
          0,
          AppSpacing.xl,
          AppSpacing.xl,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(l10n.mrDeclineTitle, style: AppTypography.h2(c.ink)),
            const SizedBox(height: AppSpacing.sm),
            Text(l10n.mrDeclineHint, style: AppTypography.small(c.muted)),
            const SizedBox(height: AppSpacing.base),
            for (final reason in DeclineReason.values) ...[
              AppOptionTile(
                label: declineReasonLabel(l10n, reason),
                selected: _reason == reason,
                // Tapping the chosen reason again clears it: the reason is optional.
                onTap: () =>
                    setState(() => _reason = _reason == reason ? null : reason),
              ),
              const SizedBox(height: AppSpacing.sm),
            ],
            const SizedBox(height: AppSpacing.sm),
            AppButton(
              label: l10n.mrDeclineJob,
              onPressed: () =>
                  Navigator.of(context).pop(DeclineChoice(_reason)),
            ),
          ],
        ),
      ),
    );
  }
}
