import 'package:flutter/services.dart';

/// Shared tactile feedback helpers across AutoCare.
class AppHaptics {
  const AppHaptics._();

  static Future<void> tap() => HapticFeedback.lightImpact();

  static Future<void> primaryTap() => HapticFeedback.mediumImpact();

  static Future<void> selection() => HapticFeedback.selectionClick();

  static Future<void> success() => HapticFeedback.mediumImpact();

  /// Rising 3-beat celebratory haptic cadence synchronized with success-burst
  /// animations (`0`: light -> `1`: medium -> `2`: heavy).
  static Future<void> celebrateStep(int step) {
    return switch (step) {
      0 => HapticFeedback.lightImpact(),
      1 => HapticFeedback.mediumImpact(),
      _ => HapticFeedback.heavyImpact(),
    };
  }

  /// Tactile error cue for failed form validation or submission errors.
  static Future<void> error() async {
    await HapticFeedback.heavyImpact();
    await HapticFeedback.vibrate();
  }
}
