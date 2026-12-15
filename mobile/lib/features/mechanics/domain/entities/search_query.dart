import 'package:equatable/equatable.dart';

import 'geo_point.dart';

/// The radii drivers can choose (US-10): 10, then 20, then 40 km.
const List<int> searchRadiiKm = [10, 20, 40];

/// One mechanic search from a neighbourhood (US-08) or, if the driver
/// chose to share it, their location (US-09). Exactly one origin is sent.
class SearchQuery extends Equatable {
  const SearchQuery({
    required this.serviceId,
    required this.neighbourhood,
    this.radiusKm = 10,
    this.includeUnavailable = false,
    this.location,
  });

  final String serviceId;
  final String neighbourhood;
  final int radiusKm;

  /// Also list mechanics who reported they are unavailable.
  final bool includeUnavailable;

  /// Set only after "Use my location" (F2). Takes the place of [neighbourhood].
  final GeoPoint? location;

  /// For headers: "Near you" or "Near Osu".
  String get originLabel => location != null ? 'you' : neighbourhood;

  SearchQuery copyWith({
    String? neighbourhood,
    int? radiusKm,
    bool? includeUnavailable,
  }) => SearchQuery(
    serviceId: serviceId,
    neighbourhood: neighbourhood ?? this.neighbourhood,
    radiusKm: radiusKm ?? this.radiusKm,
    includeUnavailable: includeUnavailable ?? this.includeUnavailable,
    location: location,
  );

  @override
  List<Object?> get props => [
    serviceId,
    neighbourhood,
    radiusKm,
    includeUnavailable,
    location,
  ];
}
