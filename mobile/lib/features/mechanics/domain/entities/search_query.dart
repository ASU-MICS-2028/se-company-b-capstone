import 'package:equatable/equatable.dart';

/// The radii drivers can choose (US-10): 10, then 20, then 40 km.
const List<int> searchRadiiKm = [10, 20, 40];

/// One mechanic search by neighbourhood (US-08).
class SearchQuery extends Equatable {
  const SearchQuery({
    required this.serviceId,
    required this.neighbourhood,
    this.radiusKm = 10,
  });

  final String serviceId;
  final String neighbourhood;
  final int radiusKm;

  SearchQuery copyWith({int? radiusKm}) => SearchQuery(
    serviceId: serviceId,
    neighbourhood: neighbourhood,
    radiusKm: radiusKm ?? this.radiusKm,
  );

  @override
  List<Object?> get props => [serviceId, neighbourhood, radiusKm];
}
