import 'package:flutter/material.dart';

import '../../../../core/widgets/design_system.dart';
import '../../domain/mechanic_display.dart';

/// F8 · Contact the garage.
///
/// D-007: a demo garage only gets this explanation, never a phone number,
/// and nothing is called or sent. Live contact isn't decided yet, so real
/// listings say so instead of guessing.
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
              'Contact ${displayName(name)}',
              style: AppTypography.h2(c.ink),
            ),
            const SizedBox(height: AppSpacing.md),
            Text(
              isDemo
                  ? 'Demo garage, made up for testing. In the live app you '
                        'would call or message from here. No call or message '
                        'is sent.'
                  : "Contact details for this garage aren't in the app yet.",
              style: AppTypography.small(c.muted),
            ),
            const SizedBox(height: AppSpacing.md),
            AppButton(
              label: 'OK',
              onPressed: () => Navigator.of(sheetContext).pop(),
            ),
          ],
        ),
      ),
    ),
  );
}
