import 'package:equatable/equatable.dart';

/// What a mechanic can report on My listing (M1). `unknown` is never sent:
/// the server derives it from a report older than 24 hours.
enum ReportableAvailability { available, busy, unavailable }

/// The signed-in mechanic's own listing (`GET /mechanic/listing`, M1–M3).
class MyListing extends Equatable {
  const MyListing({
    required this.id,
    required this.name,
    required this.neighbourhood,
    required this.services,
    required this.reportedStatus,
    required this.reportedAt,
    required this.paused,
    required this.pausedReason,
    required this.isDemo,
    this.published = true,
  });

  final String id;
  final String name;
  final String neighbourhood;
  final List<ListingService> services;

  /// What the mechanic last reported, even if it's now over 24 hours old.
  /// Null when they have never reported.
  final ReportableAvailability? reportedStatus;
  final DateTime? reportedAt;

  /// Suspended by an admin (US-27, M3): availability can't be changed.
  final bool paused;

  /// The admin's reason, shown only to this mechanic, never to drivers.
  final String? pausedReason;
  final bool isDemo;

  /// False until Nkenten assesses a first service (H6): drivers can't find
  /// the listing yet.
  final bool published;

  /// "Assessed by Nkenten" once at least one service has been checked.
  bool get hasAssessedService =>
      services.any((s) => s.verification == ServiceVerification.assessed);

  MyListing withAvailability(
    ReportableAvailability status,
    DateTime reportedAt,
  ) => MyListing(
    id: id,
    name: name,
    neighbourhood: neighbourhood,
    services: services,
    reportedStatus: status,
    reportedAt: reportedAt,
    paused: paused,
    pausedReason: pausedReason,
    isDemo: isDemo,
    published: published,
  );

  @override
  List<Object?> get props => [
    id,
    name,
    neighbourhood,
    services,
    reportedStatus,
    reportedAt,
    paused,
    pausedReason,
    isDemo,
    published,
  ];
}

enum ServiceVerification { assessed, selfReported, pending }

class ListingService extends Equatable {
  const ListingService({
    required this.category,
    required this.label,
    required this.verification,
  });

  final String category;
  final String label;
  final ServiceVerification verification;

  @override
  List<Object?> get props => [category, label, verification];
}
