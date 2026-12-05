import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/result/result.dart';
import '../../domain/entities/vehicle_inputs.dart';
import '../../domain/entities/vehicle_reminder_summary.dart';
import '../../domain/repositories/vehicles_repository.dart';
import 'vehicle_detail_state.dart';

class VehicleDetailCubit extends Cubit<VehicleDetailState> {
  VehicleDetailCubit(this._repository) : super(const VehicleDetailState());

  final VehiclesRepository _repository;

  Future<void> loadVehicle(int vehicleId) async {
    emit(state.copyWith(status: VehicleDetailStatus.loading, clearError: true));
    final result = await _repository.getVehicle(vehicleId);
    switch (result) {
      case Success(:final value):
        List<VehicleReminderItemEntity> reminders = const [];
        if (value.isRemindersSupported) {
          final remRes = await _repository.listVehicleReminders(vehicleId);
          if (remRes is Success<List<VehicleReminderItemEntity>>) {
            reminders = remRes.value;
          }
        }
        emit(
          state.copyWith(
            status: VehicleDetailStatus.loaded,
            vehicle: value,
            reminders: reminders,
            clearError: true,
          ),
        );
      case Err(:final failure):
        emit(
          state.copyWith(
            status: VehicleDetailStatus.error,
            errorMessage: failure.message,
          ),
        );
    }
  }

  void selectTab(VehicleDetailTab tab) {
    emit(state.copyWith(activeTab: tab));
  }

  Future<bool> updateVehicle(UpdateVehicleInput input) async {
    final current = state.vehicle;
    if (current == null) return false;
    emit(state.copyWith(isSaving: true, clearError: true));
    final result = await _repository.updateVehicle(current.id, input);
    switch (result) {
      case Success(:final value):
        List<VehicleReminderItemEntity> reminders = state.reminders;
        if (value.isRemindersSupported) {
          final remRes = await _repository.listVehicleReminders(value.id);
          if (remRes is Success<List<VehicleReminderItemEntity>>) {
            reminders = remRes.value;
          }
        } else {
          reminders = const [];
        }
        emit(
          state.copyWith(
            vehicle: value,
            reminders: reminders,
            isSaving: false,
            clearError: true,
          ),
        );
        return true;
      case Err(:final failure):
        emit(
          state.copyWith(
            isSaving: false,
            errorMessage: failure.message,
          ),
        );
        return false;
    }
  }

  Future<bool> deleteVehicle() async {
    final current = state.vehicle;
    if (current == null) return false;
    emit(state.copyWith(isSaving: true, clearError: true));
    final result = await _repository.deleteVehicle(current.id);
    switch (result) {
      case Success():
        emit(state.copyWith(isSaving: false, deleted: true));
        return true;
      case Err(:final failure):
        emit(
          state.copyWith(
            isSaving: false,
            errorMessage: failure.message,
          ),
        );
        return false;
    }
  }
}
