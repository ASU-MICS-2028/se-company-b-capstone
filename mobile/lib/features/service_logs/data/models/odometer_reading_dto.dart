import '../../../../core/sync/sync_status.dart';
import '../../domain/entities/odometer_reading_entity.dart';

class OdometerReadingDto extends OdometerReadingEntity {
  const OdometerReadingDto({
    required super.id,
    required super.vehicleId,
    required super.odometerKm,
    required super.readAt,
    super.source,
  }) : super(syncStatus: SyncStatus.synced);

  factory OdometerReadingDto.fromJson(
    Map<String, dynamic> json,
    int vehicleId,
  ) {
    return OdometerReadingDto(
      id: _asInt(json['id']) ?? 0,
      vehicleId: vehicleId,
      odometerKm: _asInt(json['odometer_km']) ?? 0,
      readAt: json['read_at'] != null
          ? DateTime.parse(json['read_at'] as String)
          : DateTime.now().toUtc(),
      source: (json['source'] as String?) ?? 'manual',
    );
  }

  static int? _asInt(Object? raw) {
    if (raw == null) return null;
    if (raw is int) return raw;
    if (raw is num) return raw.round();
    if (raw is String) return double.tryParse(raw)?.round();
    return null;
  }
}
