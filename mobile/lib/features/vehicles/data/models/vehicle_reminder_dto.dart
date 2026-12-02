import '../../domain/entities/vehicle_reminder_summary.dart';
import 'vehicle_dto.dart';

class VehicleReminderItemDto extends VehicleReminderItemEntity {
  const VehicleReminderItemDto({
    super.ruleId,
    required super.serviceKey,
    required super.label,
    required super.status,
    required super.stateLabel,
    super.dueDate,
    super.dueOdometerKm,
    super.intervalKm,
    super.lastServiceOdometerKm,
    super.currentOdometerKm,
    required super.explanation,
  });

  factory VehicleReminderItemDto.fromJson(Map<String, dynamic> json) {
    final lastService = json['last_service'];
    final lastOdo = lastService is Map<String, dynamic>
        ? parseKmValue(lastService['odometer_km'])
        : null;

    return VehicleReminderItemDto(
      ruleId: json['rule_id'] as String?,
      serviceKey: (json['service_key'] as String?) ?? '',
      label: (json['label'] as String?) ?? '',
      status: _parseStatus(json['state'] as String?),
      stateLabel: (json['state_label'] as String?) ?? 'Schedule unknown',
      dueDate: json['due_date'] is String
          ? DateTime.tryParse(json['due_date'] as String)
          : null,
      dueOdometerKm: parseKmValue(json['due_odometer_km']),
      intervalKm: parseKmValue(json['interval_km']),
      lastServiceOdometerKm: lastOdo,
      currentOdometerKm: parseKmValue(json['current_odometer_km']),
      explanation: (json['explanation'] as String?) ?? '',
    );
  }

  static VehicleReminderStatus _parseStatus(String? raw) {
    switch (raw) {
      case 'overdue':
        return VehicleReminderStatus.overdue;
      case 'approaching':
        return VehicleReminderStatus.approaching;
      case 'ok':
        return VehicleReminderStatus.ok;
      default:
        return VehicleReminderStatus.unknown;
    }
  }
}
