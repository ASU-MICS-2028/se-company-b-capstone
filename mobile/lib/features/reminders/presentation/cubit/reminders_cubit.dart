import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/error/failures.dart';
import '../../../../core/result/result.dart';
import '../../../service_logs/domain/entities/service_log_inputs.dart';
import '../../../service_logs/domain/repositories/service_logs_repository.dart';
import '../../domain/entities/reminder_entity.dart';
import '../../domain/repositories/reminders_repository.dart';
import 'reminders_state.dart';

/// Manages Section E reminders, snooze (D-005), odometer updates (E6), and
/// Honda Maintenance Minder prompts (E7/E8).
class RemindersCubit extends Cubit<RemindersState> {
  RemindersCubit(
    this._remindersRepository,
    this._serviceLogsRepository, {
    DateTime Function()? clock,
  }) : _clock = clock ?? DateTime.now,
       super(const RemindersState());

  static const int maxSnoozeDays = 30;

  final RemindersRepository _remindersRepository;
  final ServiceLogsRepository _serviceLogsRepository;
  final DateTime Function() _clock;
  bool _isMinderVehicle = false;

  DateTime get currentTime => _clock();

  Future<void> loadReminders(
    int vehicleId, {
    bool isMinderVehicle = false,
  }) async {
    _isMinderVehicle = isMinderVehicle;
    emit(
      state.copyWith(
        status: RemindersStatus.loading,
        vehicleId: vehicleId,
        clearError: true,
      ),
    );
    await _fetchAll(vehicleId);
  }

  Future<void> refresh() async {
    if (state.vehicleId == 0) return;
    await _fetchAll(state.vehicleId);
  }

  Future<void> _fetchAll(int vehicleId) async {
    final remRes = await _remindersRepository.getVehicleReminders(vehicleId);
    if (isClosed) return;

    switch (remRes) {
      case Success(:final value):
        List<MinderPromptEntity> prompts = state.minderPrompts;
        if (_isMinderVehicle) {
          final promptRes = await _remindersRepository.listMinderPrompts(
            vehicleId,
          );
          if (promptRes is Success<List<MinderPromptEntity>>) {
            prompts = promptRes.value;
          }
        }
        if (isClosed) return;
        emit(
          state.copyWith(
            status: RemindersStatus.loaded,
            vehicleId: vehicleId,
            vehicleReminders: value,
            minderPrompts: prompts,
            isBusy: false,
            clearError: true,
          ),
        );
      case Err(:final failure):
        emit(
          state.copyWith(
            status: RemindersStatus.error,
            vehicleId: vehicleId,
            isBusy: false,
            errorMessage: failure.message,
          ),
        );
    }
  }

  /// Snoozes a non-overdue reminder up to 30 days from today (D-005).
  Future<Result<ReminderEntity>> snoozeReminder(
    ReminderEntity reminder,
    DateTime until,
  ) async {
    if (!reminder.canSnooze || reminder.ruleId == null) {
      return const Err(
        ValidationFailure(
          "Overdue reminders can't be snoozed.",
          code: 'cannot_snooze_overdue',
        ),
      );
    }

    final now = _clock();
    final today = DateTime(now.year, now.month, now.day);
    final target = DateTime(until.year, until.month, until.day);
    final diffDays = target.difference(today).inDays;
    if (diffDays <= 0) {
      return const Err(
        ValidationFailure('Choose a future date.', code: 'snooze_date_in_past'),
      );
    }
    if (diffDays > maxSnoozeDays) {
      return const Err(
        ValidationFailure(
          'Snooze is limited to 30 days.',
          code: 'snooze_too_long',
        ),
      );
    }

    emit(state.copyWith(isBusy: true, clearError: true));
    final res = await _remindersRepository.snoozeReminder(
      vehicleId: state.vehicleId,
      ruleId: reminder.ruleId!,
      serviceKey: reminder.serviceKey,
      until: target,
    );
    if (res is Success<ReminderEntity>) {
      await _fetchAll(state.vehicleId);
    } else if (!isClosed) {
      emit(state.copyWith(isBusy: false));
    }
    return res;
  }

  /// Saves an odometer reading (E6) through the offline-first SQLite queue and
  /// refreshes reminders immediately when saved online.
  Future<Result<SaveOdometerReadingOutcome>> updateOdometer({
    required int odometerKm,
    bool confirmLower = false,
    bool confirmJump = false,
  }) async {
    emit(state.copyWith(isBusy: true, clearError: true));
    final res = await _serviceLogsRepository.saveOdometerReading(
      state.vehicleId,
      CreateOdometerReadingInput(
        odometerKm: odometerKm,
        confirmLower: confirmLower,
        confirmJump: confirmJump,
      ),
    );
    if (res is Success<SaveOdometerReadingOutcome> &&
        !res.value.needsConfirmation) {
      if (!res.value.savedOffline) {
        await _fetchAll(state.vehicleId);
      } else if (!isClosed) {
        emit(state.copyWith(isBusy: false));
      }
    } else if (!isClosed) {
      emit(state.copyWith(isBusy: false));
    }
    return res;
  }

  /// Reports an active Honda Maintenance Minder dashboard code (E8).
  Future<Result<MinderPromptEntity>> reportMinderCode(String code) async {
    final trimmed = code.trim().toUpperCase();
    if (trimmed.isEmpty) {
      return const Err(
        ValidationFailure(
          'Enter a dashboard code.',
          code: 'missing_dashboard_code',
        ),
      );
    }
    emit(state.copyWith(isBusy: true, clearError: true));
    final res = await _remindersRepository.reportMinderPrompt(
      vehicleId: state.vehicleId,
      code: trimmed,
    );
    if (res is Success<MinderPromptEntity>) {
      await _fetchAll(state.vehicleId);
    } else if (!isClosed) {
      emit(state.copyWith(isBusy: false));
    }
    return res;
  }

  /// Clears a previously reported Honda Maintenance Minder code.
  Future<Result<MinderPromptEntity>> clearMinderPrompt(int promptId) async {
    emit(state.copyWith(isBusy: true, clearError: true));
    final res = await _remindersRepository.clearMinderPrompt(
      vehicleId: state.vehicleId,
      promptId: promptId,
    );
    if (res is Success<MinderPromptEntity>) {
      await _fetchAll(state.vehicleId);
    } else if (!isClosed) {
      emit(state.copyWith(isBusy: false));
    }
    return res;
  }
}
