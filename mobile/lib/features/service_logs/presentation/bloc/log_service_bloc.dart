import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/error/failures.dart';
import '../../../../core/result/result.dart';
import '../../domain/entities/service_key.dart';
import '../../domain/entities/service_log_inputs.dart';
import '../../domain/repositories/service_logs_repository.dart';
import '../../domain/validators/service_log_validator.dart';
import 'log_service_event.dart';
import 'log_service_state.dart';

/// 4-step Log a Service wizard BLoC (Figma D1–D4, D6, G8; US-04 & ADR-007).
class LogServiceBloc extends Bloc<LogServiceEvent, LogServiceState> {
  LogServiceBloc(
    this._repository, {
    DateTime Function()? clock,
  }) : _clock = clock ?? DateTime.now,
       super(const LogServiceState()) {
    on<LogServiceInitialized>(_onInitialized);
    on<LogServiceKeyToggled>(_onKeyToggled);
    on<LogServiceStep1Submitted>(_onStep1Submitted);
    on<LogServiceDateChanged>(_onDateChanged);
    on<LogServiceStep2Submitted>(_onStep2Submitted);
    on<LogServiceOdometerChanged>(_onOdometerChanged);
    on<LogServiceOdometerSkipped>(_onOdometerSkipped);
    on<LogServiceStep3Submitted>(_onStep3Submitted);
    on<LogServiceOdometerConfirmed>(_onOdometerConfirmed);
    on<LogServiceOdometerConfirmationCleared>(_onConfirmationCleared);
    on<LogServiceOilSpecChanged>(_onOilSpecChanged);
    on<LogServiceNotesChanged>(_onNotesChanged);
    on<LogServiceSubmitted>(_onSubmitted);
    on<LogServiceStepBack>(_onStepBack);
  }

  final ServiceLogsRepository _repository;
  final DateTime Function() _clock;

  void _onInitialized(
    LogServiceInitialized event,
    Emitter<LogServiceState> emit,
  ) {
    final now = _clock();
    final today = DateTime(now.year, now.month, now.day);
    emit(
      state.copyWith(
        vehicleId: event.vehicleId,
        vehicleTitle: event.vehicleTitle,
        serviceDate: state.serviceDate ?? today,
        latestOdometerKm: event.latestOdometerKm,
        latestOdometerDate: event.latestOdometerDate,
      ),
    );
  }

  void _onKeyToggled(
    LogServiceKeyToggled event,
    Emitter<LogServiceState> emit,
  ) {
    final next = List<ServiceKey>.from(state.selectedServices);
    if (next.contains(event.serviceKey)) {
      next.remove(event.serviceKey);
    } else {
      next.add(event.serviceKey);
    }
    emit(state.copyWith(selectedServices: next, clearError: true));
  }

  void _onStep1Submitted(
    LogServiceStep1Submitted event,
    Emitter<LogServiceState> emit,
  ) {
    if (state.selectedServices.isEmpty) {
      emit(
        state.copyWith(
          errorMessage: 'Pick at least one service to continue.',
        ),
      );
      return;
    }
    final now = _clock();
    final today = DateTime(now.year, now.month, now.day);
    emit(
      state.copyWith(
        step: 2,
        serviceDate: state.serviceDate ?? today,
        clearError: true,
      ),
    );
  }

  void _onDateChanged(
    LogServiceDateChanged event,
    Emitter<LogServiceState> emit,
  ) {
    final error = ServiceLogValidator.validateServiceDate(
      event.serviceDate,
      now: _clock(),
    );
    emit(
      state.copyWith(
        serviceDate: DateTime(
          event.serviceDate.year,
          event.serviceDate.month,
          event.serviceDate.day,
        ),
        dateError: error,
        clearDateError: error == null,
        confirmLower: false,
        confirmJump: false,
        clearPendingConfirmation: true,
        clearError: true,
      ),
    );
  }

  void _onStep2Submitted(
    LogServiceStep2Submitted event,
    Emitter<LogServiceState> emit,
  ) {
    final now = _clock();
    final selected =
        state.serviceDate ?? DateTime(now.year, now.month, now.day);
    final error = ServiceLogValidator.validateServiceDate(selected, now: now);
    if (error != null) {
      emit(state.copyWith(dateError: error, clearError: true));
      return;
    }
    emit(
      state.copyWith(
        step: 3,
        serviceDate: selected,
        clearDateError: true,
        clearError: true,
      ),
    );
  }

  void _onOdometerChanged(
    LogServiceOdometerChanged event,
    Emitter<LogServiceState> emit,
  ) {
    emit(
      state.copyWith(
        odometerText: event.rawText,
        confirmLower: false,
        confirmJump: false,
        clearOdometerError: true,
        clearPendingConfirmation: true,
        clearError: true,
      ),
    );
  }

  void _onOdometerSkipped(
    LogServiceOdometerSkipped event,
    Emitter<LogServiceState> emit,
  ) {
    emit(
      state.copyWith(
        step: 4,
        odometerText: '',
        clearParsedOdometerKm: true,
        clearOdometerError: true,
        clearPendingConfirmation: true,
        confirmLower: false,
        confirmJump: false,
        clearError: true,
      ),
    );
  }

  void _onStep3Submitted(
    LogServiceStep3Submitted event,
    Emitter<LogServiceState> emit,
  ) {
    final parsed = ServiceLogValidator.parseOptionalOdometer(
      state.odometerText,
    );
    if (parsed.error != null) {
      emit(
        state.copyWith(
          odometerError: parsed.error,
          clearPendingConfirmation: true,
          clearError: true,
        ),
      );
      return;
    }

    final km = parsed.value;
    if (km == null) {
      emit(
        state.copyWith(
          step: 4,
          clearParsedOdometerKm: true,
          clearOdometerError: true,
          clearPendingConfirmation: true,
          confirmLower: false,
          confirmJump: false,
          clearError: true,
        ),
      );
      return;
    }

    final now = _clock();
    final serviceDate =
        state.serviceDate ?? DateTime(now.year, now.month, now.day);
    final reason = ServiceLogValidator.checkOdometerAgainstLatest(
      odometerKm: km,
      serviceDate: serviceDate,
      latestOdometerKm: state.latestOdometerKm,
      latestReadingDate: state.latestOdometerDate,
      now: now,
    );

    final alreadyConfirmed =
        (reason == OdometerConfirmationReason.lowerThanLatest &&
            state.confirmLower) ||
        (reason == OdometerConfirmationReason.unusualJump && state.confirmJump);

    if (reason != null && !alreadyConfirmed) {
      emit(
        state.copyWith(
          parsedOdometerKm: km,
          clearOdometerError: true,
          pendingConfirmationReason: reason,
          confirmationLatestKm: state.latestOdometerKm,
          clearError: true,
        ),
      );
      return;
    }

    emit(
      state.copyWith(
        step: 4,
        parsedOdometerKm: km,
        clearOdometerError: true,
        clearPendingConfirmation: true,
        clearError: true,
      ),
    );
  }

  void _onOdometerConfirmed(
    LogServiceOdometerConfirmed event,
    Emitter<LogServiceState> emit,
  ) {
    final reason = state.pendingConfirmationReason;
    if (reason == null) return;

    final parsed = ServiceLogValidator.parseOptionalOdometer(
      state.odometerText,
    );
    emit(
      state.copyWith(
        step: 4,
        parsedOdometerKm: parsed.value ?? state.parsedOdometerKm,
        confirmLower:
            state.confirmLower ||
            reason == OdometerConfirmationReason.lowerThanLatest,
        confirmJump:
            state.confirmJump ||
            reason == OdometerConfirmationReason.unusualJump,
        clearPendingConfirmation: true,
        clearOdometerError: true,
        clearError: true,
      ),
    );
  }

  void _onConfirmationCleared(
    LogServiceOdometerConfirmationCleared event,
    Emitter<LogServiceState> emit,
  ) {
    emit(
      state.copyWith(
        clearPendingConfirmation: true,
        clearOdometerError: true,
      ),
    );
  }

  void _onOilSpecChanged(
    LogServiceOilSpecChanged event,
    Emitter<LogServiceState> emit,
  ) {
    emit(state.copyWith(oilSpecAnswer: event.answer, clearError: true));
  }

  void _onNotesChanged(
    LogServiceNotesChanged event,
    Emitter<LogServiceState> emit,
  ) {
    emit(state.copyWith(notes: event.notes, clearError: true));
  }

  Future<void> _onSubmitted(
    LogServiceSubmitted event,
    Emitter<LogServiceState> emit,
  ) async {
    if (state.isSubmitting) return;
    final now = _clock();
    final serviceDate =
        state.serviceDate ?? DateTime(now.year, now.month, now.day);

    final dateError = ServiceLogValidator.validateServiceDate(
      serviceDate,
      now: now,
    );
    if (dateError != null) {
      emit(state.copyWith(step: 2, dateError: dateError, clearError: true));
      return;
    }

    emit(state.copyWith(status: LogServiceStatus.submitting, clearError: true));

    final input = CreateServiceLogInput(
      serviceKeys: state.selectedServices,
      serviceDate: serviceDate,
      odometerKm: state.parsedOdometerKm,
      confirmLower: state.confirmLower,
      confirmJump: state.confirmJump,
      oilMeetsSpec: state.includesOilService
          ? state.oilSpecAnswer.apiValue
          : null,
      notes: state.notes.trim().isEmpty ? null : state.notes.trim(),
    );

    final result = await _repository.saveServiceLog(state.vehicleId, input);
    switch (result) {
      case Success(:final value):
        if (value.needsConfirmation) {
          emit(
            state.copyWith(
              step: 3,
              status: LogServiceStatus.editing,
              pendingConfirmationReason: value.confirmationReason,
              confirmationMessage: value.confirmationMessage,
              confirmationLatestKm:
                  value.latestOdometerKm ?? state.latestOdometerKm,
              clearError: true,
            ),
          );
          return;
        }
        emit(
          state.copyWith(
            status: value.savedOffline
                ? LogServiceStatus.savedOffline
                : LogServiceStatus.savedOnline,
            savedLogs: value.logs,
            clearError: true,
          ),
        );
      case Err(:final failure):
        if (failure is ValidationFailure && failure.code == 'future_date') {
          emit(
            state.copyWith(
              step: 2,
              status: LogServiceStatus.editing,
              dateError: "The date can't be in the future.",
              clearError: true,
            ),
          );
          return;
        }
        emit(
          state.copyWith(
            status: LogServiceStatus.editing,
            errorMessage: failure.message,
          ),
        );
    }
  }

  void _onStepBack(LogServiceStepBack event, Emitter<LogServiceState> emit) {
    if (state.step <= 1) return;
    emit(
      state.copyWith(
        step: state.step - 1,
        clearPendingConfirmation: true,
        clearError: true,
      ),
    );
  }
}
