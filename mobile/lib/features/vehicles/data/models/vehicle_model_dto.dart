import '../../domain/entities/vehicle_enums.dart';
import '../../domain/entities/vehicle_model_entity.dart';

class VehicleModelDto extends VehicleModelEntity {
  const VehicleModelDto({
    required super.catalogueId,
    required super.make,
    required super.model,
    required super.yearFrom,
    required super.yearTo,
    required super.powertrains,
    required super.rulesSupported,
    super.note,
  });

  factory VehicleModelDto.fromJson(Map<String, dynamic> json) {
    final rawPowertrains = (json['powertrains'] as List<dynamic>? ?? const []);
    return VehicleModelDto(
      catalogueId: json['catalogue_id'] as String,
      make: json['make'] as String,
      model: json['model'] as String,
      yearFrom: (json['year_from'] as num).toInt(),
      yearTo: (json['year_to'] as num).toInt(),
      powertrains: rawPowertrains
          .map((e) => Powertrain.fromApi(e as String?))
          .toList(),
      rulesSupported: (json['rules_supported'] as bool?) ?? false,
      note: json['note'] as String?,
    );
  }
}
