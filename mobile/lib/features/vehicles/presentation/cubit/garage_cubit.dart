import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/result/result.dart';
import '../../domain/entities/vehicle_entity.dart';
import '../../domain/entities/vehicle_reminder_summary.dart';
import '../../domain/repositories/vehicles_repository.dart';
import 'garage_state.dart';

class GarageCubit extends Cubit<GarageState> {
  GarageCubit(this._repository) : super(const GarageState());

  final VehiclesRepository _repository;

  Future<void> loadGarage() async {
    emit(state.copyWith(status: GarageStatus.loading, clearError: true));
    final result = await _repository.listVehicles();
    switch (result) {
      case Success(:final value):
        final reminders = await _loadRemindersFor(value);
        emit(
          state.copyWith(
            status: GarageStatus.loaded,
            vehicles: value,
            remindersByVehicle: reminders,
            clearError: true,
          ),
        );
      case Err(:final failure):
        emit(
          state.copyWith(
            status: GarageStatus.error,
            errorMessage: failure.message,
          ),
        );
    }
  }

  void toggleTimeline() {
    emit(state.copyWith(timelineExpanded: !state.timelineExpanded));
  }

  Future<Map<int, List<VehicleReminderItemEntity>>> _loadRemindersFor(
    List<VehicleEntity> vehicles,
  ) async {
    final map = <int, List<VehicleReminderItemEntity>>{};
    for (final v in vehicles) {
      if (!v.isRemindersSupported) {
        map[v.id] = const [];
        continue;
      }
      final res = await _repository.listVehicleReminders(v.id);
      if (res is Success<List<VehicleReminderItemEntity>>) {
        map[v.id] = res.value;
      } else {
        map[v.id] = const [];
      }
    }
    return map;
  }
}
