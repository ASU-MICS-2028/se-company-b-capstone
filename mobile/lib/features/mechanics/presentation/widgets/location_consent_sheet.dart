import 'package:flutter/material.dart';

import '../../../../core/widgets/design_system.dart';

/// F2 · Use my location? Explains why before the phone asks (US-09).
/// Returns true only if the driver taps "Use my location".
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
              'Use your location for this search?',
              style: AppTypography.h2(c.ink),
            ),
            const SizedBox(height: AppSpacing.md),
            Text(
              'Used once for this search. Never saved or shared.',
              style: AppTypography.small(c.muted),
            ),
            const SizedBox(height: AppSpacing.md),
            AppButton(
              label: 'Use my location',
              onPressed: () => Navigator.of(sheetContext).pop(true),
            ),
            Center(
              child: TextButton(
                onPressed: () => Navigator.of(sheetContext).pop(false),
                child: Text('Not now', style: AppTypography.label(c.accent)),
              ),
            ),
          ],
        ),
      ),
    ),
  );
  return agreed ?? false;
}
