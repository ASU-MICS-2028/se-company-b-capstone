import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../../../../core/widgets/design_system.dart';

/// C5 · Take or choose a photo of the car (US-02, US-19).
///
/// Returns the picked image, scaled down to at most 1600 px so it uploads
/// quickly on mobile data and stays well under the 5 MB server limit. Returns
/// null if the driver backs out or the picker fails.
Future<Uint8List?> pickCarPhoto(BuildContext context) async {
  final c = context.colors;
  final source = await showModalBottomSheet<ImageSource>(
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
            Text('Add a photo of your car', style: AppTypography.h2(c.ink)),
            const SizedBox(height: AppSpacing.md),
            Text(
              'Only you can see it. It helps you tell your cars apart.',
              style: AppTypography.small(c.muted),
            ),
            const SizedBox(height: AppSpacing.md),
            AppButton(
              label: 'Take a photo',
              onPressed: () =>
                  Navigator.of(sheetContext).pop(ImageSource.camera),
            ),
            const SizedBox(height: AppSpacing.sm),
            AppButton(
              label: 'Choose from your photos',
              variant: AppButtonVariant.secondary,
              onPressed: () =>
                  Navigator.of(sheetContext).pop(ImageSource.gallery),
            ),
          ],
        ),
      ),
    ),
  );
  if (source == null) return null;
  try {
    final file = await ImagePicker().pickImage(
      source: source,
      maxWidth: 1600,
      maxHeight: 1600,
      imageQuality: 80,
    );
    return file == null ? null : await file.readAsBytes();
  } on Exception {
    return null; // camera unavailable or permission refused
  }
}
