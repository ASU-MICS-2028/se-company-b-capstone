import 'package:flutter/material.dart';

import '../../../../core/widgets/design_system.dart';
import '../../domain/mechanic_display.dart';
import '../../../../l10n/l10n.dart';

/// F8 · "Call the garage" (F7, F10, F12).
///
/// D-007: a demo garage only gets this explanation, never a phone number,
/// and nothing is called. The API has no live phone numbers yet, so real
/// listings say so instead of guessing. A call never books a service; that
/// is "Request service" (F11, #216).
Future<void> showContactSheet(
  BuildContext context, {
  required String name,
  required bool isDemo,
}) {
  final c = context.colors;
  return showModalBottomSheet<void>(
    context: context,
    backgroundColor: c.surface,
    showDragHandle: true,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
    ),
    builder: (sheetContext) => SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.xl,
          0,
          AppSpacing.xl,
          AppSpacing.xxl,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              context.l10n.mechCallName(displayName(name)),
              style: AppTypography.h2(c.ink),
            ),
            const SizedBox(height: AppSpacing.md),
            Text(
              isDemo
                  ? context.l10n.mechDemoContact
                  : context.l10n.mechNoContactDetails,
              style: AppTypography.small(c.muted),
            ),
            const SizedBox(height: AppSpacing.md),
            AppButton(
              label: context.l10n.commonOk,
              onPressed: () => Navigator.of(sheetContext).pop(),
            ),
          ],
        ),
      ),
    ),
  );
}
