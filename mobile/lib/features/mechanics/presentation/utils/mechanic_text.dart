import 'package:intl/intl.dart';

import '../../../../l10n/l10n.dart';
import '../../domain/entities/availability.dart';

// Translated display lines for mechanic results and profiles. Pure
// functions of AppLocalizations so they unit test without widgets
// (test/features/mechanics/presentation/mechanic_text_test.dart).

/// "Osu · about 1.7 km". The distance is approximate (matching spec rule 5).
String distanceLine(AppLocalizations l10n, String neighbourhood, double km) =>
    l10n.mechDistance(
      neighbourhood,
      NumberFormat('0.0', l10n.localeName).format(km),
    );

/// "just now", "45 min ago", "3 h ago", "2 days ago".
String timeAgo(AppLocalizations l10n, DateTime reportedAt, DateTime now) {
  final minutes = now.difference(reportedAt).inMinutes;
  if (minutes < 1) return l10n.mechJustNow;
  if (minutes < 60) return l10n.mechMinutesAgo(minutes);
  final hours = minutes ~/ 60;
  if (hours < 48) return l10n.mechHoursAgo(hours);
  return l10n.mechDaysAgo(hours ~/ 24);
}

String _statusWords(AppLocalizations l10n, AvailabilityStatus status) =>
    switch (status) {
      AvailabilityStatus.available => l10n.mechAvailable,
      AvailabilityStatus.busy => l10n.mechBusy,
      AvailabilityStatus.unavailable => l10n.mechUnavailable,
      AvailabilityStatus.unknown => l10n.mechAvailabilityUnknown,
    };

/// "Available · reported 2 h ago", or "Availability unknown · last report 3 days ago".
String availabilityLine(
  AppLocalizations l10n,
  Availability availability,
  DateTime now,
) {
  final reportedAt = availability.reportedAt;
  if (availability.status == AvailabilityStatus.unknown) {
    return reportedAt == null
        ? l10n.mechAvailabilityUnknown
        : l10n.mechUnknownLastReport(timeAgo(l10n, reportedAt, now));
  }
  final words = _statusWords(l10n, availability.status);
  return reportedAt == null
      ? words
      : l10n.mechReported(words, timeAgo(l10n, reportedAt, now));
}

/// "1 not checked for brake service", "3 not checked for diagnostics".
String notCheckedLabel(AppLocalizations l10n, int count, String serviceLabel) =>
    l10n.mechNotChecked(count, serviceLabel.toLowerCase());

// Profile (F7, F10).

/// "Osu · works within 10 km". Whole numbers drop the ".0".
String serviceAreaLine(
  AppLocalizations l10n,
  String neighbourhood,
  double radiusKm,
) {
  final pattern = radiusKm == radiusKm.roundToDouble() ? '0' : '0.0';
  return l10n.mechServiceArea(
    neighbourhood,
    NumberFormat(pattern, l10n.localeName).format(radiusKm),
  );
}

/// F7: "Available · 2 h ago (not an arrival time)".
/// F10: "Availability unknown. Call before you go."
String profileAvailabilityLine(
  AppLocalizations l10n,
  Availability availability,
  DateTime now,
) {
  if (availability.status == AvailabilityStatus.unknown) {
    return l10n.mechUnknownCallFirst;
  }
  final words = _statusWords(l10n, availability.status);
  final reportedAt = availability.reportedAt;
  if (reportedAt == null) return words;
  return l10n.mechProfileAgo(words, timeAgo(l10n, reportedAt, now));
}

/// "Assessed 15 Nov 2026 by a Nkenten assessor."
String assessedByLine(AppLocalizations l10n, DateTime assessedOn) => l10n
    .mechAssessedBy(DateFormat('d MMM y', l10n.localeName).format(assessedOn));

/// "1 more skill, not checked", "3 more skills, not checked".
String moreSkillsLabel(AppLocalizations l10n, int count) =>
    l10n.mechMoreSkills(count);
