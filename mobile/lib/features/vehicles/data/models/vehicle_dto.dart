import '../../domain/entities/vehicle_entity.dart';
import '../../domain/entities/vehicle_enums.dart';
import '../../domain/entities/vehicle_inputs.dart';

class VehicleDto extends VehicleEntity {
  const VehicleDto({
    required super.id,
    super.catalogueId,
    required super.make,
    required super.model,
    required super.modelYear,
    required super.powertrain,
    required super.bodyStyle,
    required super.sourceMarket,
    required super.drivingCondition,
    super.regularDustyGravelOrVisibleSoot,
    super.lastOilMeetsSpec,
    super.handbookConfirmed,
    super.nickname,
    required super.reminderSupport,
    super.latestOdometerKm,
    super.latestOdometerAt,
    super.photoUpdatedAt,
  });

  factory VehicleDto.fromJson(Map<String, dynamic> json) {
    return VehicleDto(
      id: (json['id'] as num).toInt(),
      catalogueId: json['catalogue_id'] as String?,
      make: (json['make'] as String?) ?? '',
      model: (json['model'] as String?) ?? '',
      modelYear: (json['model_year'] as num).toInt(),
      powertrain: Powertrain.fromApi(json['powertrain'] as String?),
      bodyStyle: BodyStyle.fromApi(json['body_style'] as String?),
      sourceMarket: SourceMarket.fromApi(json['source_market'] as String?),
      drivingCondition: DrivingCondition.fromApi(
        json['driving_condition'] as String?,
      ),
      regularDustyGravelOrVisibleSoot:
          json['regular_dusty_gravel_or_visible_soot'] as bool?,
      lastOilMeetsSpec: json['last_oil_meets_spec'] as bool?,
      handbookConfirmed: (json['handbook_confirmed'] as bool?) ?? false,
      nickname: json['nickname'] as String?,
      reminderSupport: ReminderSupport.fromApi(
        json['reminder_support'] as String?,
      ),
      latestOdometerKm: parseKmValue(json['latest_odometer_km']),
      latestOdometerAt: json['latest_odometer_at'] is String
          ? DateTime.tryParse(json['latest_odometer_at'] as String)
          : null,
      photoUpdatedAt: json['photo_updated_at'] is String
          ? DateTime.tryParse(json['photo_updated_at'] as String)
          : null,
    );
  }

  static Map<String, dynamic> createToJson(CreateVehicleInput input) {
    return <String, dynamic>{
      if (input.catalogueId != null) 'catalogue_id': input.catalogueId,
      'make': input.make.trim(),
      'model': input.model.trim(),
      'model_year': input.modelYear,
      'powertrain': input.powertrain.apiValue,
      'body_style': input.bodyStyle.apiValue,
      'source_market': input.sourceMarket.apiValue,
      'driving_condition': input.drivingCondition.apiValue,
      if (input.regularDustyGravelOrVisibleSoot != null)
        'regular_dusty_gravel_or_visible_soot':
            input.regularDustyGravelOrVisibleSoot,
      if (input.lastOilMeetsSpec != null)
        'last_oil_meets_spec': input.lastOilMeetsSpec,
      'handbook_confirmed': input.handbookConfirmed,
      if (input.nickname != null && input.nickname!.trim().isNotEmpty)
        'nickname': input.nickname!.trim(),
      'odometer_km': input.odometerKm,
    };
  }

  static Map<String, dynamic> updateToJson(UpdateVehicleInput input) {
    return <String, dynamic>{
      if (input.bodyStyle != null) 'body_style': input.bodyStyle!.apiValue,
      if (input.sourceMarket != null)
        'source_market': input.sourceMarket!.apiValue,
      if (input.drivingCondition != null)
        'driving_condition': input.drivingCondition!.apiValue,
      if (input.regularDustyGravelOrVisibleSoot != null)
        'regular_dusty_gravel_or_visible_soot':
            input.regularDustyGravelOrVisibleSoot,
      if (input.lastOilMeetsSpec != null)
        'last_oil_meets_spec': input.lastOilMeetsSpec,
      if (input.handbookConfirmed != null)
        'handbook_confirmed': input.handbookConfirmed,
      if (input.nickname != null) 'nickname': input.nickname!.trim(),
    };
  }
}

int? parseKmValue(dynamic raw) {
  if (raw == null) return null;
  if (raw is int) return raw;
  if (raw is num) return raw.round();
  if (raw is String) {
    return double.tryParse(raw)?.round();
  }
  return null;
}
