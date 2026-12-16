import 'package:equatable/equatable.dart';

/// Where a job came from. For this release everything is `nkenten` (an admin
/// assigned it); `driver` is kept for the driver-side request flow.
enum RequestSource { driver, nkenten }

enum RequestStatus { pending, accepted, declined }

/// M6: the optional reason a mechanic gives. Stored for Nkenten only; the
/// driver is never told.
enum DeclineReason {
  tooFar('too_far'),
  busy('busy'),
  notMyJob('not_my_job');

  const DeclineReason(this.apiName);

  final String apiName;
}

/// The driver, shared only once the mechanic accepts (FR-18). On a demo
/// request [phone] is always null (D-007).
class RequestDriver extends Equatable {
  const RequestDriver({required this.name, this.phone});

  final String name;
  final String? phone;

  @override
  List<Object?> get props => [name, phone];
}

/// One job request on M4–M7 (`GET /mechanic/requests`).
class JobRequest extends Equatable {
  const JobRequest({
    required this.id,
    required this.source,
    required this.title,
    required this.neighbourhood,
    required this.distanceKm,
    required this.status,
    required this.isDemo,
    required this.createdAt,
    this.vehicle,
    this.note,
    this.respondedAt,
    this.driver,
  });

  final int id;
  final RequestSource source;
  final String title;
  final String neighbourhood;
  final double? distanceKm;
  final String? vehicle;
  final String? note;
  final RequestStatus status;
  final bool isDemo;
  final DateTime createdAt;
  final DateTime? respondedAt;
  final RequestDriver? driver;

  bool get isPending => status == RequestStatus.pending;

  @override
  List<Object?> get props => [
    id,
    source,
    title,
    neighbourhood,
    distanceKm,
    vehicle,
    note,
    status,
    isDemo,
    createdAt,
    respondedAt,
    driver,
  ];
}
