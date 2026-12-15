import 'dart:convert';

import 'package:autocare_mobile/features/mechanic_app/domain/entities/my_listing.dart';

/// A token shaped like the backend's (`<payload>.<signature>`), for [role].
String tokenFor(String role) {
  final payload = base64Url
      .encode(utf8.encode(jsonEncode({'sub': 7, 'role': role, 'exp': 0})))
      .replaceAll('=', '');
  return '$payload.signature';
}

MyListing listing({
  ReportableAvailability? reportedStatus = ReportableAvailability.available,
  DateTime? reportedAt,
  bool paused = false,
  String? pausedReason,
  ServiceVerification verification = ServiceVerification.assessed,
  bool published = true,
}) => MyListing(
  id: 'M12',
  name: 'DEMO - Kojo Auto Works',
  neighbourhood: 'Osu',
  services: [
    ListingService(
      category: 'brake_service',
      label: 'Brake service',
      verification: verification,
    ),
  ],
  reportedStatus: reportedStatus,
  reportedAt: reportedAt ?? DateTime.utc(2026, 11, 23, 6),
  paused: paused,
  pausedReason: pausedReason,
  isDemo: true,
  published: published,
);
