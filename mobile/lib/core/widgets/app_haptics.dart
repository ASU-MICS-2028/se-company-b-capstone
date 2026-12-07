import 'package:flutter/services.dart';

/// Shared tactile feedback helpers across AutoCare.
class AppHaptics {
  const AppHaptics._();

  static Future<void> tap() => HapticFeedback.lightImpact();

  static Future<void> primaryTap() => HapticFeedback.mediumImpact();

  static Future<void> selection() => HapticFeedback.selectionClick();

  static Future<void> success() => HapticFeedback.mediumImpact();

  /// Tactile error cue for failed form validation or submission errors.
  static Future<void> error() async {
    await HapticFeedback.heavyImpact();
    await HapticFeedback.vibrate();
  }
}
