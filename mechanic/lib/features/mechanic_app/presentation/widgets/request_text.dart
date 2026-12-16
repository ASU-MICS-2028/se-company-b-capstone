import 'package:intl/intl.dart';

import 'package:autocare_mobile/l10n/l10n.dart';
import '../../domain/entities/job_request.dart';

// Display lines for a request card. Pure functions of AppLocalizations.

/// "Labone · 1.7 km away", or "Assigned by Nkenten · Osu · 0.6 km".
String requestPlaceLine(AppLocalizations l10n, JobRequest r) {
  final km = r.distanceKm;
  final kmText = km == null
      ? null
      : NumberFormat('0.0', l10n.localeName).format(km);
  if (r.source == RequestSource.nkenten) {
    return kmText == null
        ? l10n.mrAssignedNoDistance(r.neighbourhood)
        : l10n.mrAssigned(r.neighbourhood, kmText);
  }
  return kmText == null
      ? r.neighbourhood
      : l10n.mrAway(r.neighbourhood, kmText);
}

/// "Now", "4 min", "3 h", "2 days": how long ago the request came in.
String requestAge(AppLocalizations l10n, DateTime createdAt, DateTime now) {
  final minutes = now.difference(createdAt).inMinutes;
  if (minutes < 1) return l10n.mrAgeNow;
  if (minutes < 60) return l10n.mrAgeMinutes(minutes);
  final hours = minutes ~/ 60;
  if (hours < 24) return l10n.mrAgeHours(hours);
  return l10n.mrAgeDays(hours ~/ 24);
}

String declineReasonLabel(AppLocalizations l10n, DeclineReason reason) =>
    switch (reason) {
      DeclineReason.tooFar => l10n.mrReasonTooFar,
      DeclineReason.busy => l10n.mrReasonBusy,
      DeclineReason.notMyJob => l10n.mrReasonNotMyJob,
    };
