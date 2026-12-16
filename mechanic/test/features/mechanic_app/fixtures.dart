import 'dart:convert';

import 'package:autocare_mechanic/features/mechanic_app/domain/entities/job_request.dart';
import 'package:autocare_mechanic/features/mechanic_app/domain/entities/my_listing.dart';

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

JobRequest jobRequest({
  int id = 12,
  RequestStatus status = RequestStatus.pending,
  RequestSource source = RequestSource.nkenten,
  String title = "Car won't start",
  String neighbourhood = 'Osu',
  double? distanceKm = 0.6,
  String? vehicle = 'Toyota Corolla 2025',
  String? note = 'Parked outside the Osu Castle gate.',
  bool isDemo = true,
  DateTime? createdAt,
  RequestDriver? driver,
}) => JobRequest(
  id: id,
  source: source,
  title: title,
  neighbourhood: neighbourhood,
  distanceKm: distanceKm,
  vehicle: vehicle,
  note: note,
  status: status,
  isDemo: isDemo,
  createdAt: createdAt ?? DateTime.utc(2026, 12, 15, 9, 48),
  driver: driver,
);
