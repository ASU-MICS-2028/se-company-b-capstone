import 'package:equatable/equatable.dart';

import '../../domain/entities/reminder_entity.dart';
import '../../../../core/error/failures.dart';

enum RemindersStatus { initial, loading, loaded, error }

class RemindersState extends Equatable {
  const RemindersState({
    this.status = RemindersStatus.initial,
    this.vehicleId = 0,
    this.vehicleReminders,
    this.minderPrompts = const [],
    this.isBusy = false,
    this.error,
  });

  final RemindersStatus status;
  final int vehicleId;
  final VehicleRemindersEntity? vehicleReminders;
  final List<MinderPromptEntity> minderPrompts;
  final bool isBusy;
  final Failure? error;

  List<ReminderEntity> get reminders => vehicleReminders?.reminders ?? const [];

  bool get isScheduleSupported =>
      vehicleReminders?.isScheduleSupported ?? false;

  bool get hasStaleOdometer => vehicleReminders?.hasStaleOdometer ?? false;

  List<MinderPromptEntity> get activeMinderPrompts =>
      minderPrompts.where((p) => p.isActive).toList();

  RemindersState copyWith({
    RemindersStatus? status,
    int? vehicleId,
    VehicleRemindersEntity? vehicleReminders,
    List<MinderPromptEntity>? minderPrompts,
    bool? isBusy,
    Failure? error,
    bool clearError = false,
  }) {
    return RemindersState(
      status: status ?? this.status,
      vehicleId: vehicleId ?? this.vehicleId,
      vehicleReminders: vehicleReminders ?? this.vehicleReminders,
      minderPrompts: minderPrompts ?? this.minderPrompts,
      isBusy: isBusy ?? this.isBusy,
      error: clearError ? null : (error ?? this.error),
    );
  }

  @override
  List<Object?> get props => [
    status,
    vehicleId,
    vehicleReminders,
    minderPrompts,
    isBusy,
    error,
  ];
}
