import 'package:equatable/equatable.dart';

import 'vehicle_enums.dart';

class VehicleModelEntity extends Equatable {
  const VehicleModelEntity({
    required this.catalogueId,
    required this.make,
    required this.model,
    required this.yearFrom,
    required this.yearTo,
    required this.powertrains,
    required this.rulesSupported,
    this.note,
  });

  final String catalogueId;
  final String make;
  final String model;
  final int yearFrom;
  final int yearTo;
  final List<Powertrain> powertrains;
  final bool rulesSupported;
  final String? note;

  bool coversYear(int year) => year >= yearFrom && year <= yearTo;

  @override
  List<Object?> get props => [
    catalogueId,
    make,
    model,
    yearFrom,
    yearTo,
    powertrains,
    rulesSupported,
    note,
  ];
}
