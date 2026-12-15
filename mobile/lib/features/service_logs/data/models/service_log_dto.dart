import '../../../../core/sync/sync_queue_item.dart';
import '../../../../core/sync/sync_status.dart';
import '../../domain/entities/service_key.dart';
import '../../domain/entities/service_log_entity.dart';

class ServiceLogDto extends ServiceLogEntity {
  const ServiceLogDto({
    required super.id,
    required super.vehicleId,
    required super.serviceKey,
    required super.serviceDate,
    required super.createdAt,
    super.odometerKm,
    super.confirmed,
    super.oilMeetsSpec,
    super.minderResetOn,
    super.notes,
  }) : super(syncStatus: SyncStatus.synced);

  factory ServiceLogDto.fromJson(Map<String, dynamic> json, int vehicleId) {
    return ServiceLogDto(
      id: _asInt(json['id']) ?? 0,
      vehicleId: vehicleId,
      serviceKey: ServiceKey.fromWire(json['service_key'] as String?),
      serviceDate: DateTime.parse(json['service_date'] as String),
      odometerKm: _asInt(json['odometer_km']),
      confirmed: (json['confirmed'] as bool?) ?? false,
      oilMeetsSpec: json['oil_meets_spec'] as bool?,
      minderResetOn: json['minder_reset_on'] != null
          ? DateTime.tryParse(json['minder_reset_on'] as String)
          : null,
      notes: json['notes'] as String?,
      createdAt: json['created_at'] != null
          ? DateTime.parse(json['created_at'] as String)
          : DateTime.now().toUtc(),
    );
  }

  CachedServiceLogRecord toCacheRecord() {
    return CachedServiceLogRecord(
      serverId: id ?? 0,
      vehicleId: vehicleId,
      serviceKey: serviceKey.wire,
      serviceDate: _isoDate(serviceDate),
      odometerKm: odometerKm,
      confirmed: confirmed,
      oilMeetsSpec: oilMeetsSpec,
      minderResetOn: minderResetOn != null ? _isoDate(minderResetOn!) : null,
      notes: notes,
      createdAt: createdAt,
    );
  }

  static ServiceLogEntity fromCacheRecord(CachedServiceLogRecord record) {
    return ServiceLogEntity(
      id: record.serverId,
      vehicleId: record.vehicleId,
      serviceKey: ServiceKey.fromWire(record.serviceKey),
      serviceDate: DateTime.parse(record.serviceDate),
      odometerKm: record.odometerKm,
      confirmed: record.confirmed,
      oilMeetsSpec: record.oilMeetsSpec,
      minderResetOn: record.minderResetOn != null
          ? DateTime.tryParse(record.minderResetOn!)
          : null,
      notes: record.notes,
      createdAt: record.createdAt,
      syncStatus: SyncStatus.synced,
    );
  }

  /// Expands a local queued `service_log` mutation into displayable [ServiceLogEntity] rows.
  static List<ServiceLogEntity> fromQueueItem(SyncQueueItem item) {
    final payload = item.payloadMap;
    final rawKeys = (payload['service_keys'] as List<dynamic>?) ?? const [];
    final keys = rawKeys.isEmpty
        ? const [ServiceKey.other]
        : rawKeys.map((k) => ServiceKey.fromWire(k?.toString())).toList();
    final rawDate = payload['service_date'] as String?;
    final serviceDate = rawDate != null
        ? (DateTime.tryParse(rawDate) ?? item.createdAt)
        : item.createdAt;
    final rawMinder = payload['minder_reset_on'] as String?;

    return keys
        .map(
          (key) => ServiceLogEntity(
            clientId: item.clientId,
            vehicleId: item.vehicleId,
            serviceKey: key,
            serviceDate: serviceDate,
            odometerKm: _asInt(payload['odometer_km']),
            confirmed:
                (payload['confirm_lower'] as bool? ?? false) ||
                (payload['confirm_jump'] as bool? ?? false),
            oilMeetsSpec: payload['oil_meets_spec'] as bool?,
            minderResetOn: rawMinder != null
                ? DateTime.tryParse(rawMinder)
                : null,
            notes: payload['notes'] as String?,
            createdAt: item.createdAt,
            syncStatus: item.status,
            conflictCode: item.conflictCode,
            conflictMessage: item.conflictMessage,
            conflictLatestOdometerKm: item.conflictLatestOdometerKm,
          ),
        )
        .toList();
  }

  static int? _asInt(Object? raw) {
    if (raw == null) return null;
    if (raw is int) return raw;
    if (raw is num) return raw.round();
    if (raw is String) return double.tryParse(raw)?.round();
    return null;
  }

  static String _isoDate(DateTime date) {
    final y = date.year.toString().padLeft(4, '0');
    final m = date.month.toString().padLeft(2, '0');
    final d = date.day.toString().padLeft(2, '0');
    return '$y-$m-$d';
  }
}
