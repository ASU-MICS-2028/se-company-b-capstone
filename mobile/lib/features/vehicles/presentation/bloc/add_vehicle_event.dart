import 'dart:typed_data';

import 'package:equatable/equatable.dart';

import '../../domain/entities/vehicle_enums.dart';

sealed class AddVehicleEvent extends Equatable {
  const AddVehicleEvent();

  @override
  List<Object?> get props => [];
}

class AddVehicleCatalogueRequested extends AddVehicleEvent {
  const AddVehicleCatalogueRequested();
}

class AddVehicleManualModeToggled extends AddVehicleEvent {
  const AddVehicleManualModeToggled(this.isManual);

  final bool isManual;

  @override
  List<Object?> get props => [isManual];
}

class AddVehicleMakeChanged extends AddVehicleEvent {
  const AddVehicleMakeChanged(this.make);

  final String make;

  @override
  List<Object?> get props => [make];
}

class AddVehicleModelChanged extends AddVehicleEvent {
  const AddVehicleModelChanged(this.model);

  final String model;

  @override
  List<Object?> get props => [model];
}

class AddVehicleYearChanged extends AddVehicleEvent {
  const AddVehicleYearChanged(this.year);

  final int year;

  @override
  List<Object?> get props => [year];
}

class AddVehicleSourceMarketChanged extends AddVehicleEvent {
  const AddVehicleSourceMarketChanged(this.sourceMarket);

  final SourceMarket sourceMarket;

  @override
  List<Object?> get props => [sourceMarket];
}

class AddVehiclePowertrainChanged extends AddVehicleEvent {
  const AddVehiclePowertrainChanged(this.powertrain);

  final Powertrain powertrain;

  @override
  List<Object?> get props => [powertrain];
}

class AddVehicleBodyStyleChanged extends AddVehicleEvent {
  const AddVehicleBodyStyleChanged(this.bodyStyle);

  final BodyStyle bodyStyle;

  @override
  List<Object?> get props => [bodyStyle];
}

class AddVehicleDrivingConditionChanged extends AddVehicleEvent {
  const AddVehicleDrivingConditionChanged(this.drivingCondition);

  final DrivingCondition drivingCondition;

  @override
  List<Object?> get props => [drivingCondition];
}

class AddVehicleOdometerChanged extends AddVehicleEvent {
  const AddVehicleOdometerChanged(this.rawOdometer);

  final String rawOdometer;

  @override
  List<Object?> get props => [rawOdometer];
}

class AddVehicleHandbookConfirmedChanged extends AddVehicleEvent {
  const AddVehicleHandbookConfirmedChanged(this.confirmed);

  final bool confirmed;

  @override
  List<Object?> get props => [confirmed];
}

class AddVehicleStepContinued extends AddVehicleEvent {
  const AddVehicleStepContinued();
}

class AddVehicleStepBacked extends AddVehicleEvent {
  const AddVehicleStepBacked();
}

class AddVehicleSubmitted extends AddVehicleEvent {
  const AddVehicleSubmitted({this.photo});

  /// Optional photo (C5). Uploaded once the car is saved.
  final Uint8List? photo;

  @override
  List<Object?> get props => [photo];
}
