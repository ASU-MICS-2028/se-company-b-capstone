import 'package:equatable/equatable.dart';

import 'vehicle_enums.dart';

class CreateVehicleInput extends Equatable {
  const CreateVehicleInput({
    this.catalogueId,
    required this.make,
    required this.model,
    required this.modelYear,
    required this.powertrain,
    this.bodyStyle = BodyStyle.unknown,
    this.sourceMarket = SourceMarket.unknown,
    this.drivingCondition = DrivingCondition.unknown,
    this.regularDustyGravelOrVisibleSoot,
    this.lastOilMeetsSpec,
    this.handbookConfirmed = false,
    this.nickname,
    required this.odometerKm,
  });

  final String? catalogueId;
  final String make;
  final String model;
  final int modelYear;
  final Powertrain powertrain;
  final BodyStyle bodyStyle;
  final SourceMarket sourceMarket;
  final DrivingCondition drivingCondition;
  final bool? regularDustyGravelOrVisibleSoot;
  final bool? lastOilMeetsSpec;
  final bool handbookConfirmed;
  final String? nickname;
  final int odometerKm;

  @override
  List<Object?> get props => [
    catalogueId,
    make,
    model,
    modelYear,
    powertrain,
    bodyStyle,
    sourceMarket,
    drivingCondition,
    regularDustyGravelOrVisibleSoot,
    lastOilMeetsSpec,
    handbookConfirmed,
    nickname,
    odometerKm,
  ];
}

class UpdateVehicleInput extends Equatable {
  const UpdateVehicleInput({
    this.bodyStyle,
    this.sourceMarket,
    this.drivingCondition,
    this.regularDustyGravelOrVisibleSoot,
    this.lastOilMeetsSpec,
    this.handbookConfirmed,
    this.nickname,
  });

  final BodyStyle? bodyStyle;
  final SourceMarket? sourceMarket;
  final DrivingCondition? drivingCondition;
  final bool? regularDustyGravelOrVisibleSoot;
  final bool? lastOilMeetsSpec;
  final bool? handbookConfirmed;
  final String? nickname;

  @override
  List<Object?> get props => [
    bodyStyle,
    sourceMarket,
    drivingCondition,
    regularDustyGravelOrVisibleSoot,
    lastOilMeetsSpec,
    handbookConfirmed,
    nickname,
  ];
}
