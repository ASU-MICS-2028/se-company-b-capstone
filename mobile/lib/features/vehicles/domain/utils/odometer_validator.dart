import '../../../../core/validation/odometer_input_error.dart';

/// Validates and formats odometer readings per D-002 and AT-US02-3a/3b/3c.
class OdometerValidator {
  const OdometerValidator._();

  static const int minKm = 0;
  static const int maxKm = 1000000;

  /// Returns why [raw] is invalid, or `null` when it is a valid whole km (0..1,000,000).
  static OdometerInputError? validate(String? raw) {
    final cleaned = _stripSeparators(raw ?? '');
    if (cleaned.isEmpty) {
      return OdometerInputError.empty;
    }
    if (cleaned.startsWith('-')) {
      return OdometerInputError.negative;
    }
    if (cleaned.contains('.') || !RegExp(r'^\d+$').hasMatch(cleaned)) {
      return OdometerInputError.notWholeNumber;
    }
    final parsed = int.tryParse(cleaned);
    if (parsed == null || parsed < minKm || parsed > maxKm) {
      return OdometerInputError.outOfRange;
    }
    return null;
  }

  /// Parses a validated odometer string into a whole integer.
  static int? parse(String? raw) {
    if (validate(raw) != null) return null;
    return int.tryParse(_stripSeparators(raw ?? ''));
  }

  /// Formats `53000` as `53 000` (matching Figma v2 spacing).
  static String formatKm(int km) {
    final digits = km.abs().toString();
    final buffer = StringBuffer();
    for (var i = 0; i < digits.length; i++) {
      final remaining = digits.length - i;
      if (i > 0 && remaining % 3 == 0) {
        buffer.write(' ');
      }
      buffer.write(digits[i]);
    }
    return km < 0 ? '-$buffer' : buffer.toString();
  }

  static String _stripSeparators(String input) =>
      input.trim().replaceAll(RegExp(r'[\s,]'), '');
}
