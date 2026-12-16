import 'package:equatable/equatable.dart';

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
    this.photoUpdatedAt,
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

  /// Set when the driver added a photo (US-19). Also the cache key for it.
  final DateTime? photoUpdatedAt;

  bool get hasPhoto => photoUpdatedAt != null;

  bool get isManual => catalogueId == null;

  bool get isRemindersSupported =>
      reminderSupport == ReminderSupport.supported;

  String get displayTitle {
    final trimmed = nickname?.trim();
    if (trimmed != null && trimmed.isNotEmpty) return trimmed;
    return '$make $model $modelYear';
  }

  String get shortTitle => '$model $modelYear';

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
    photoUpdatedAt,
  ];
}
