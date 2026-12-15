import 'package:flutter/material.dart';

import '../../../../core/widgets/design_system.dart';
import '../../../../l10n/l10n.dart';

/// F2 · Use my location? Explains why before the phone asks (US-09).
/// Returns true only if the driver taps context.l10n.mechUseMyLocation.
Future<bool> showLocationConsentSheet(BuildContext context) async {
  final c = context.colors;
  final agreed = await showModalBottomSheet<bool>(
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
              context.l10n.mechLocationTitle,
              style: AppTypography.h2(c.ink),
            ),
            const SizedBox(height: AppSpacing.md),
            Text(
              context.l10n.mechLocationBody,
              style: AppTypography.small(c.muted),
            ),
            const SizedBox(height: AppSpacing.md),
            AppButton(
              label: context.l10n.mechUseMyLocation,
              onPressed: () => Navigator.of(sheetContext).pop(true),
            ),
            Center(
              child: TextButton(
                onPressed: () => Navigator.of(sheetContext).pop(false),
                child: Text(
                  context.l10n.commonNotNow,
                  style: AppTypography.label(c.accent),
                ),
              ),
            ),
          ],
        ),
      ),
    ),
  );
  return agreed ?? false;
}
