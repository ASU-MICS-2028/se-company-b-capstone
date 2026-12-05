import 'package:equatable/equatable.dart';

/// The radii drivers can choose (US-10): 10, then 20, then 40 km.
const List<int> searchRadiiKm = [10, 20, 40];

/// One mechanic search by neighbourhood (US-08).
class SearchQuery extends Equatable {
  const SearchQuery({
    required this.serviceId,
    required this.neighbourhood,
    this.radiusKm = 10,
    this.includeUnavailable = false,
  });

  final String serviceId;
  final String neighbourhood;
  final int radiusKm;

  /// Also list mechanics who reported they are unavailable.
  final bool includeUnavailable;

  SearchQuery copyWith({
    String? neighbourhood,
    int? radiusKm,
    bool? includeUnavailable,
  }) => SearchQuery(
    serviceId: serviceId,
    neighbourhood: neighbourhood ?? this.neighbourhood,
    radiusKm: radiusKm ?? this.radiusKm,
    includeUnavailable: includeUnavailable ?? this.includeUnavailable,
  );

  @override
  List<Object?> get props => [
    serviceId,
    neighbourhood,
    radiusKm,
    includeUnavailable,
  ];
}
