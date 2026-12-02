import 'package:equatable/equatable.dart';

import '../utils/odometer_validator.dart';
import 'vehicle_enums.dart';

class VehicleEntity extends Equatable {
  const VehicleEntity({
    required this.id,
    this.catalogueId,
    required this.make,
    required this.model,
    required this.modelYear,
    required this.powertrain,
    required this.bodyStyle,
    required this.sourceMarket,
    required this.drivingCondition,
    this.regularDustyGravelOrVisibleSoot,
    this.lastOilMeetsSpec,
    this.handbookConfirmed = false,
    this.nickname,
    required this.reminderSupport,
    this.latestOdometerKm,
    this.latestOdometerAt,
  });

  final int id;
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
  final ReminderSupport reminderSupport;
  final int? latestOdometerKm;
  final DateTime? latestOdometerAt;

  bool get isManual => catalogueId == null;

  bool get isRemindersSupported =>
      reminderSupport == ReminderSupport.supported;

  String get displayTitle {
    final trimmed = nickname?.trim();
    if (trimmed != null && trimmed.isNotEmpty) return trimmed;
    return '$make $model $modelYear';
  }

  String get shortTitle => '$model $modelYear';

  String get powertrainBodyLabel {
    if (bodyStyle == BodyStyle.unknown || bodyStyle == BodyStyle.other) {
      return powertrain.displayLabel;
    }
    return '${powertrain.displayLabel} ${bodyStyle.displayLabel.toLowerCase()}';
  }

  String get odometerLabel {
    if (latestOdometerKm == null) return 'Odometer not set';
    return '${OdometerValidator.formatKm(latestOdometerKm!)} km';
  }

  String get homeSubtitle => '$powertrainBodyLabel · $odometerLabel';

  String get detailSubtitle {
    final parts = <String>[
      powertrainBodyLabel,
      if (sourceMarket != SourceMarket.unknown) sourceMarket.apiValue,
      odometerLabel,
    ];
    return parts.join(' · ');
  }

  @override
  List<Object?> get props => [
    id,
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
    reminderSupport,
    latestOdometerKm,
    latestOdometerAt,
  ];
}
