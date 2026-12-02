import 'package:equatable/equatable.dart';

import '../../domain/entities/vehicle_entity.dart';
import '../../domain/entities/vehicle_reminder_summary.dart';

enum VehicleDetailStatus { initial, loading, loaded, error }

enum VehicleDetailTab { overview, reminders, history }

class VehicleDetailState extends Equatable {
  const VehicleDetailState({
    this.status = VehicleDetailStatus.initial,
    this.vehicle,
    this.reminders = const [],
    this.activeTab = VehicleDetailTab.reminders,
    this.isSaving = false,
    this.deleted = false,
    this.errorMessage,
  });

  final VehicleDetailStatus status;
  final VehicleEntity? vehicle;
  final List<VehicleReminderItemEntity> reminders;
  final VehicleDetailTab activeTab;
  final bool isSaving;
  final bool deleted;
  final String? errorMessage;

  VehicleDetailState copyWith({
    VehicleDetailStatus? status,
    VehicleEntity? vehicle,
    List<VehicleReminderItemEntity>? reminders,
    VehicleDetailTab? activeTab,
    bool? isSaving,
    bool? deleted,
    String? errorMessage,
    bool clearError = false,
  }) {
    return VehicleDetailState(
      status: status ?? this.status,
      vehicle: vehicle ?? this.vehicle,
      reminders: reminders ?? this.reminders,
      activeTab: activeTab ?? this.activeTab,
      isSaving: isSaving ?? this.isSaving,
      deleted: deleted ?? this.deleted,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
    );
  }

  @override
  List<Object?> get props => [
    status,
    vehicle,
    reminders,
    activeTab,
    isSaving,
    deleted,
    errorMessage,
  ];
}
