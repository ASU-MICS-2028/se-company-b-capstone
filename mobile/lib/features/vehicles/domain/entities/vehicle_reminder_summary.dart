import 'package:equatable/equatable.dart';

enum VehicleReminderStatus { overdue, approaching, ok, unknown }

class VehicleReminderItemEntity extends Equatable {
  const VehicleReminderItemEntity({
    this.ruleId,
    required this.serviceKey,
    required this.label,
    required this.status,
    required this.stateLabel,
    this.dueDate,
    this.dueOdometerKm,
    this.intervalKm,
    this.lastServiceOdometerKm,
    this.currentOdometerKm,
    required this.explanation,
  });

  final String? ruleId;
  final String serviceKey;
  final String label;
  final VehicleReminderStatus status;
  final String stateLabel;
  final DateTime? dueDate;
  final int? dueOdometerKm;
  final int? intervalKm;
  final int? lastServiceOdometerKm;
  final int? currentOdometerKm;
  final String explanation;

  /// Approximate completion percentage for the circular progress ring on B5.
  double? get progressFraction {
    if (intervalKm == null ||
        intervalKm! <= 0 ||
        lastServiceOdometerKm == null ||
        currentOdometerKm == null) {
      return null;
    }
    final driven = currentOdometerKm! - lastServiceOdometerKm!;
    if (driven < 0) return 0;
    return (driven / intervalKm!).clamp(0.0, 1.0);
  }

  @override
  List<Object?> get props => [
    ruleId,
    serviceKey,
    label,
    status,
    stateLabel,
    dueDate,
    dueOdometerKm,
    intervalKm,
    lastServiceOdometerKm,
    currentOdometerKm,
    explanation,
  ];
}
