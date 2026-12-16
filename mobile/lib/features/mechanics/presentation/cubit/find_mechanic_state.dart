import 'package:equatable/equatable.dart';

import '../../domain/entities/search_query.dart';
import '../../domain/entities/service_category.dart';
import '../../../../core/error/failures.dart';

enum OptionsStatus { loading, ready, error }

/// F1 form state: the pick lists plus what the driver has chosen.
class FindMechanicState extends Equatable {
  const FindMechanicState({
    this.optionsStatus = OptionsStatus.loading,
    this.services = const [],
    this.neighbourhoods = const [],
    this.error,
    this.serviceId,
    this.neighbourhood = '',
    this.radiusKm = 10,
    this.unknownNeighbourhood,
    this.neighbourhoodSuggestions = const [],
    this.locating = false,
    this.locationFailure,
  });

  final OptionsStatus optionsStatus;
  final List<ServiceCategory> services;
  final List<String> neighbourhoods;
  final Failure? error;
  final String? serviceId;
  final String neighbourhood;
  final int radiusKm;

  /// F6: the name we don't cover, shown with [neighbourhoodSuggestions].
  final String? unknownNeighbourhood;
  final List<String> neighbourhoodSuggestions;

  /// F2: waiting for the phone's position.
  final bool locating;

  /// F2: why the location couldn't be used, e.g. permission denied.
  final Failure? locationFailure;

  /// "Use my location" needs a searchable service, like Search does.
  bool get canUseLocation => selectedService?.searchable == true && !locating;

  ServiceCategory? get selectedService {
    for (final s in services) {
      if (s.id == serviceId) return s;
    }
    return null;
  }

  bool get canSearch =>
      selectedService?.searchable == true && neighbourhood.trim().isNotEmpty;

  /// Null until the form is complete.
  SearchQuery? get query => canSearch
      ? SearchQuery(
          serviceId: serviceId!,
          neighbourhood: neighbourhood.trim(),
          radiusKm: radiusKm,
        )
      : null;

  FindMechanicState copyWith({
    OptionsStatus? optionsStatus,
    List<ServiceCategory>? services,
    List<String>? neighbourhoods,
    Failure? error,
    String? serviceId,
    String? neighbourhood,
    int? radiusKm,
    String? Function()? unknownNeighbourhood,
    List<String>? neighbourhoodSuggestions,
    bool? locating,
    Failure? Function()? locationFailure,
  }) => FindMechanicState(
    optionsStatus: optionsStatus ?? this.optionsStatus,
    services: services ?? this.services,
    neighbourhoods: neighbourhoods ?? this.neighbourhoods,
    error: error ?? this.error,
    serviceId: serviceId ?? this.serviceId,
    neighbourhood: neighbourhood ?? this.neighbourhood,
    radiusKm: radiusKm ?? this.radiusKm,
    // A function, so callers can set it back to null.
    unknownNeighbourhood: unknownNeighbourhood != null
        ? unknownNeighbourhood()
        : this.unknownNeighbourhood,
    neighbourhoodSuggestions:
        neighbourhoodSuggestions ?? this.neighbourhoodSuggestions,
    locating: locating ?? this.locating,
    locationFailure: locationFailure != null
        ? locationFailure()
        : this.locationFailure,
  );

  @override
  List<Object?> get props => [
    optionsStatus,
    services,
    neighbourhoods,
    error,
    serviceId,
    neighbourhood,
    radiusKm,
    unknownNeighbourhood,
    neighbourhoodSuggestions,
    locating,
    locationFailure,
  ];
}
