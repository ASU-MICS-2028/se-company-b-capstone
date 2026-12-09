import 'package:equatable/equatable.dart';

import 'availability.dart';

/// How Nkenten knows a mechanic offers the searched service
/// (`service_verification` in docs/api/contract.md).
enum ServiceVerification { assessed, selfReported, pending }

/// One mechanic in a search result list.
class MechanicMatch extends Equatable {
  const MechanicMatch({
    required this.id,
    required this.name,
    required this.neighbourhood,
    required this.distanceKm,
    required this.availability,
    required this.verification,
    required this.isDemo,
  });

  final String id;
  final String name;
  final String neighbourhood;

  /// Straight-line, already rounded half-up to 0.1 km by the server.
  final double distanceKm;
  final Availability availability;

  /// Whether Nkenten checked this mechanic for the searched service.
  /// `not_assessed` holds both self-reported and pending services.
  final ServiceVerification verification;

  bool get serviceAssessed => verification == ServiceVerification.assessed;

  /// Fictional record (D-007): always labelled DEMO.
  final bool isDemo;

  @override
  List<Object?> get props => [
    id,
    name,
    neighbourhood,
    distanceKm,
    availability,
    verification,
    isDemo,
  ];
}

/// The server's wording when checked mechanics exist but all reported
/// unavailable (`MSG_ALL_UNAVAILABLE` in backend matching.py, agreed on #33).
///
/// `hidden_unavailable` also counts unchecked mechanics, so it can't tell
/// this case apart from F5. The message is the only reliable signal until
/// the API sends a checked-only count.
const allUnavailableMessage = 'Mechanics nearby are currently unavailable';

/// `GET /mechanics/search` (US-08, US-10).
class SearchResults extends Equatable {
  const SearchResults({
    required this.radiusKm,
    required this.assessed,
    required this.notAssessed,
    this.suggestRadiusKm,
    this.hiddenUnavailable = 0,
    this.message,
  });

  final int radiusKm;

  /// Ranked best first: distance, newest report, then ID.
  final List<MechanicMatch> assessed;

  /// Self-reported or pending for this service. Shown collapsed.
  final List<MechanicMatch> notAssessed;

  /// Next radius to offer when nothing assessed was found (20, then 40).
  final int? suggestRadiusKm;

  /// Unavailable matches left out, for the "Include unavailable" control.
  final int hiddenUnavailable;

  /// Agreed empty-result wording (#33). Shown as-is.
  final String? message;

  /// Checked mechanics matched, but every one reported unavailable.
  bool get allCheckedUnavailable =>
      assessed.isEmpty && message == allUnavailableMessage;

  @override
  List<Object?> get props => [
    radiusKm,
    assessed,
    notAssessed,
    suggestRadiusKm,
    hiddenUnavailable,
    message,
  ];
}
