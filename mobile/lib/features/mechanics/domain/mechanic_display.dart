import 'entities/availability.dart';

// Display rules for mechanic results, kept free of Flutter so they are
// easy to unit test (test/features/mechanics/domain/mechanic_display_test.dart).

const _demoPrefix = 'DEMO - ';

/// Demo names come as "DEMO - Kojo Auto Works". The DEMO tag shows the label,
/// so the name drops the prefix.
String displayName(String name) =>
    name.startsWith(_demoPrefix) ? name.substring(_demoPrefix.length) : name;

/// "Kojo Auto Works" → "KA". "Labone Brake & Tyre" → "LB".
String initials(String name) {
  final words = displayName(name)
      .split(RegExp(r'\s+'))
      .where((w) => w.isNotEmpty && RegExp(r'[A-Za-z0-9]').hasMatch(w[0]))
      .toList();
  if (words.isEmpty) return '?';
  final letters = words.take(2).map((w) => w[0].toUpperCase()).join();
  return letters;
}

/// "Osu · about 1.7 km". The distance is approximate (matching spec rule 5).
String distanceLine(String neighbourhood, double distanceKm) =>
    '$neighbourhood · about ${distanceKm.toStringAsFixed(1)} km';

/// "just now", "45 min ago", "3 h ago", "2 days ago".
String timeAgo(DateTime reportedAt, DateTime now) {
  final minutes = now.difference(reportedAt).inMinutes;
  if (minutes < 1) return 'just now';
  if (minutes < 60) return '$minutes min ago';
  final hours = minutes ~/ 60;
  if (hours < 48) return '$hours h ago';
  return '${hours ~/ 24} days ago';
}

/// "Available · reported 2 h ago", or "Availability unknown · last report 3 days ago".
String availabilityLine(Availability availability, DateTime now) {
  final reportedAt = availability.reportedAt;
  if (availability.status == AvailabilityStatus.unknown) {
    return reportedAt == null
        ? 'Availability unknown'
        : 'Availability unknown · last report ${timeAgo(reportedAt, now)}';
  }
  final words = switch (availability.status) {
    AvailabilityStatus.available => 'Available',
    AvailabilityStatus.busy => 'Busy',
    AvailabilityStatus.unavailable => 'Unavailable',
    AvailabilityStatus.unknown => 'Availability unknown',
  };
  return reportedAt == null
      ? words
      : '$words · reported ${timeAgo(reportedAt, now)}';
}

/// "1 not checked for brake service", "3 not checked for diagnostics".
String notCheckedLabel(int count, String serviceLabel) =>
    '$count not checked for ${serviceLabel.toLowerCase()}';

// Profile (F7, F10).

/// "Osu · works within 10 km". Whole numbers drop the ".0".
String serviceAreaLine(String neighbourhood, double radiusKm) {
  final km = radiusKm == radiusKm.roundToDouble()
      ? radiusKm.toStringAsFixed(0)
      : radiusKm.toStringAsFixed(1);
  return '$neighbourhood · works within $km km';
}

/// F7: "Available · 2 h ago (not an arrival time)".
/// F10: "Availability unknown. Call before you go."
String profileAvailabilityLine(Availability availability, DateTime now) {
  final reportedAt = availability.reportedAt;
  final words = switch (availability.status) {
    AvailabilityStatus.available => 'Available',
    AvailabilityStatus.busy => 'Busy',
    AvailabilityStatus.unavailable => 'Unavailable',
    AvailabilityStatus.unknown => null,
  };
  if (words == null) return 'Availability unknown. Call before you go.';
  if (reportedAt == null) return words;
  return '$words · ${timeAgo(reportedAt, now)} (not an arrival time)';
}

const _months = [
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

/// "15 Nov 2026".
String shortDate(DateTime date) =>
    '${date.day} ${_months[date.month - 1]} ${date.year}';

/// "Assessed 15 Nov 2026 by a Nkenten assessor."
String assessedByLine(DateTime assessedOn) =>
    'Assessed ${shortDate(assessedOn)} by a Nkenten assessor.';

/// "1 more skill, not checked", "3 more skills, not checked".
String moreSkillsLabel(int count) => count == 1
    ? '1 more skill, not checked'
    : '$count more skills, not checked';
