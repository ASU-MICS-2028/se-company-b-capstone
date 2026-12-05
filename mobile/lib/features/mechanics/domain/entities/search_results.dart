import 'package:equatable/equatable.dart';

import 'availability.dart';

/// One mechanic in a search result list.
class MechanicMatch extends Equatable {
  const MechanicMatch({
    required this.id,
    required this.name,
    required this.neighbourhood,
    required this.distanceKm,
    required this.availability,
    required this.serviceAssessed,
    required this.isDemo,
  });

  final String id;
  final String name;
  final String neighbourhood;

  /// Straight-line, already rounded half-up to 0.1 km by the server.
  final double distanceKm;
  final Availability availability;

  /// Whether Nkenten checked this mechanic for the searched service.
  final bool serviceAssessed;

  /// Fictional record (D-007): always labelled DEMO.
  final bool isDemo;

  @override
  List<Object?> get props => [
    id,
    name,
    neighbourhood,
    distanceKm,
    availability,
    serviceAssessed,
    isDemo,
  ];
}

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
