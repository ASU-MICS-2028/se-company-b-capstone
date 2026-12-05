import 'package:equatable/equatable.dart';

import '../../domain/entities/search_query.dart';
import '../../domain/entities/service_category.dart';

enum OptionsStatus { loading, ready, error }

/// F1 form state: the pick lists plus what the driver has chosen.
class FindMechanicState extends Equatable {
  const FindMechanicState({
    this.optionsStatus = OptionsStatus.loading,
    this.services = const [],
    this.neighbourhoods = const [],
    this.errorMessage,
    this.serviceId,
    this.neighbourhood = '',
    this.radiusKm = 10,
  });

  final OptionsStatus optionsStatus;
  final List<ServiceCategory> services;
  final List<String> neighbourhoods;
  final String? errorMessage;
  final String? serviceId;
  final String neighbourhood;
  final int radiusKm;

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
    String? errorMessage,
    String? serviceId,
    String? neighbourhood,
    int? radiusKm,
  }) => FindMechanicState(
    optionsStatus: optionsStatus ?? this.optionsStatus,
    services: services ?? this.services,
    neighbourhoods: neighbourhoods ?? this.neighbourhoods,
    errorMessage: errorMessage ?? this.errorMessage,
    serviceId: serviceId ?? this.serviceId,
    neighbourhood: neighbourhood ?? this.neighbourhood,
    radiusKm: radiusKm ?? this.radiusKm,
  );

  @override
  List<Object?> get props => [
    optionsStatus,
    services,
    neighbourhoods,
    errorMessage,
    serviceId,
    neighbourhood,
    radiusKm,
  ];
}
