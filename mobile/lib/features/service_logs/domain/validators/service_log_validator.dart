import '../entities/service_log_inputs.dart';

/// Pure validation helpers for US-04 service dates and odometer readings.
class ServiceLogValidator {
  const ServiceLogValidator._();

  static const int maxOdometerKm = 1000000;
  static const int maxDailyJumpKm = 1000;

  /// Rejects dates strictly after today (AT-US04-3, Figma `D2e`).
  /// Today is explicitly allowed.
  static String? validateServiceDate(DateTime date, {DateTime? now}) {
    final reference = now ?? DateTime.now();
    final today = DateTime(reference.year, reference.month, reference.day);
    final candidate = DateTime(date.year, date.month, date.day);
    if (candidate.isAfter(today)) {
      return "The date can't be in the future.";
    }
    return null;
  }

  /// Parses an optional odometer input string into a whole-km integer (`0..1,000,000`).
  static ({int? value, String? error}) parseOptionalOdometer(String raw) {
    final cleaned = raw.replaceAll(RegExp(r'[\s,]'), '').trim();
    if (cleaned.isEmpty) {
      return (value: null, error: null);
    }
    if (cleaned.startsWith('-')) {
      return (value: null, error: 'Enter 0 or more.');
    }
    if (!RegExp(r'^\d+$').hasMatch(cleaned)) {
      return (value: null, error: 'Enter a whole number in kilometres.');
    }
    final parsed = int.tryParse(cleaned);
    if (parsed == null || parsed < 0 || parsed > maxOdometerKm) {
      return (value: null, error: 'Enter a number between 0 and 1 000 000 km.');
    }
    return (value: parsed, error: null);
  }

  /// Client-side pre-check matching backend US-04 rules (D-001, D-002, D-006):
  /// - Backdated services (before the latest reading's date) do NOT trigger a
  ///   lower-mileage warning against a newer reading (`D-006`).
  /// - Readings lower than the latest reading trigger `lowerThanLatest` (`D-001`).
  /// - Readings rising more than `1,000 km/day` trigger `unusualJump` (`D-002`).
  static OdometerConfirmationReason? checkOdometerAgainstLatest({
    required int odometerKm,
    required DateTime serviceDate,
    required int? latestOdometerKm,
    DateTime? latestReadingDate,
    DateTime? now,
  }) {
    if (latestOdometerKm == null) return null;

    final ref = now ?? DateTime.now();
    final today = DateTime(ref.year, ref.month, ref.day);
    final svcDay = DateTime(
      serviceDate.year,
      serviceDate.month,
      serviceDate.day,
    );
    final prevDay = latestReadingDate != null
        ? DateTime(
            latestReadingDate.year,
            latestReadingDate.month,
            latestReadingDate.day,
          )
        : today;

    // D-006: backdated service earlier than the latest reading date is compared
    // on the server against readings on-or-before that date, not today's latest.
    if (svcDay.isBefore(prevDay)) {
      return null;
    }

    final change = odometerKm - latestOdometerKm;
    if (change < 0) {
      return OdometerConfirmationReason.lowerThanLatest;
    }

    final days = svcDay.difference(prevDay).inDays;
    final effectiveDays = days < 1 ? 1 : days;
    if (change > maxDailyJumpKm * effectiveDays) {
      return OdometerConfirmationReason.unusualJump;
    }
    return null;
  }

  /// Formats whole kilometres with spaces (e.g. `53400` -> `'53 400'`).
  static String formatKm(int km) {
    final digits = km.toString();
    final buffer = StringBuffer();
    for (var i = 0; i < digits.length; i++) {
      final remaining = digits.length - i;
      if (i > 0 && remaining % 3 == 0) {
        buffer.write(' ');
      }
      buffer.write(digits[i]);
    }
    return buffer.toString();
  }

  /// Formats a date as `'27 Nov 2026'` matching Figma Section D copy.
  static String formatDisplayDate(DateTime date) {
    const months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ];
    return '${date.day} ${months[date.month - 1]} ${date.year}';
  }

  /// Formats a short date as `'21 Nov'` matching Figma `D3c`.
  static String formatShortDate(DateTime date) {
    const months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ];
    return '${date.day} ${months[date.month - 1]}';
  }
}
