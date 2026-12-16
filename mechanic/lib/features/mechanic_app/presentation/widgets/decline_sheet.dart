import 'package:flutter/material.dart';

import 'package:autocare_mobile/core/theme/app_tokens.dart';
import 'package:autocare_mobile/core/theme/app_typography.dart';
import 'package:autocare_mobile/core/widgets/app_button.dart';
import 'package:autocare_mobile/core/widgets/app_option_tile.dart';
import 'package:autocare_mobile/l10n/l10n.dart';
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
      // Figma `197:765` draws its own handle, at the left.
      showDragHandle: false,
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
          AppSpacing.md,
          AppSpacing.xl,
          AppSpacing.xxl,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: c.line,
                  borderRadius: BorderRadius.circular(AppRadii.xs),
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            Text(l10n.mrDeclineTitle, style: AppTypography.h2(c.ink)),
            const SizedBox(height: AppSpacing.md),
            Text(l10n.mrDeclineHint, style: AppTypography.small(c.muted)),
            const SizedBox(height: AppSpacing.md),
            for (final reason in DeclineReason.values) ...[
              AppOptionTile(
                label: declineReasonLabel(l10n, reason),
                selected: _reason == reason,
                // Tapping the chosen reason again clears it: the reason is optional.
                onTap: () =>
                    setState(() => _reason = _reason == reason ? null : reason),
              ),
              const SizedBox(height: AppSpacing.md),
            ],
            AppButton(
              label: l10n.mrDeclineJob,
              compact: true,
              onPressed: () =>
                  Navigator.of(context).pop(DeclineChoice(_reason)),
            ),
          ],
        ),
      ),
    );
  }
}
