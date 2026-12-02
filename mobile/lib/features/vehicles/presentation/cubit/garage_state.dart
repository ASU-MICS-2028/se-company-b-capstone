import 'package:equatable/equatable.dart';

import '../../domain/entities/vehicle_entity.dart';
import '../../domain/entities/vehicle_reminder_summary.dart';

enum GarageStatus { initial, loading, loaded, error }

class GarageState extends Equatable {
  const GarageState({
    this.status = GarageStatus.initial,
    this.vehicles = const [],
    this.remindersByVehicle = const {},
    this.timelineExpanded = false,
    this.errorMessage,
  });

  final GarageStatus status;
  final List<VehicleEntity> vehicles;
  final Map<int, List<VehicleReminderItemEntity>> remindersByVehicle;
  final bool timelineExpanded;
  final String? errorMessage;

  GarageState copyWith({
    GarageStatus? status,
    List<VehicleEntity>? vehicles,
    Map<int, List<VehicleReminderItemEntity>>? remindersByVehicle,
    bool? timelineExpanded,
    String? errorMessage,
    bool clearError = false,
  }) {
    return GarageState(
      status: status ?? this.status,
      vehicles: vehicles ?? this.vehicles,
      remindersByVehicle: remindersByVehicle ?? this.remindersByVehicle,
      timelineExpanded: timelineExpanded ?? this.timelineExpanded,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
    );
  }

  @override
  List<Object?> get props => [
    status,
    vehicles,
    remindersByVehicle,
    timelineExpanded,
    errorMessage,
  ];
}
