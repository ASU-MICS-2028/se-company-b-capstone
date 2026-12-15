import 'package:equatable/equatable.dart';

import '../../../../core/error/failures.dart';
import '../../../../core/validation/odometer_input_error.dart';

import '../../domain/entities/service_key.dart';
import '../../domain/entities/service_log_entity.dart';
import '../../domain/entities/service_log_inputs.dart';

enum LogServiceStatus { editing, submitting, savedOnline, savedOffline }

/// Driver answer to *"Was the oil the grade in your owner's manual?"* (D4 / R01).
enum OilSpecAnswer {
  yes(true),
  no(false),
  notSure(null);

  const OilSpecAnswer(this.apiValue);

  final bool? apiValue;
}

class LogServiceState extends Equatable {
  const LogServiceState({
    this.vehicleId = 0,
    this.vehicleTitle = '',
    this.step = 1,
    this.status = LogServiceStatus.editing,
    this.selectedServices = const [],
    this.serviceDate,
    this.dateInFuture = false,
    this.odometerText = '',
    this.parsedOdometerKm,
    this.odometerError,
    this.latestOdometerKm,
    this.latestOdometerDate,
    this.pendingConfirmationReason,
    this.confirmationMessage,
    this.confirmationLatestKm,
    this.confirmLower = false,
    this.confirmJump = false,
    this.oilSpecAnswer = OilSpecAnswer.yes,
    this.notes = '',
    this.error,
    this.savedLogs = const [],
  });

  final int vehicleId;
  final String vehicleTitle;

  /// Current wizard step: `1` (D1), `2` (D2), `3` (D3/D3c), `4` (D4).
  final int step;
  final LogServiceStatus status;
  final List<ServiceKey> selectedServices;
  final DateTime? serviceDate;
  final bool dateInFuture;
  final String odometerText;
  final int? parsedOdometerKm;
  final OdometerInputError? odometerError;
  final int? latestOdometerKm;
  final DateTime? latestOdometerDate;
  final OdometerConfirmationReason? pendingConfirmationReason;
  final String? confirmationMessage;
  final int? confirmationLatestKm;
  final bool confirmLower;
  final bool confirmJump;
  final OilSpecAnswer oilSpecAnswer;
  final String notes;
  final Failure? error;
  final List<ServiceLogEntity> savedLogs;

  bool get includesOilService => selectedServices.any((k) => k.isOilService);
  bool get isSubmitting => status == LogServiceStatus.submitting;
  bool get isSaved =>
      status == LogServiceStatus.savedOnline ||
      status == LogServiceStatus.savedOffline;
  bool get needsConfirmation => pendingConfirmationReason != null;

  int? get effectiveLatestKm => confirmationLatestKm ?? latestOdometerKm;

  LogServiceState copyWith({
    int? vehicleId,
    String? vehicleTitle,
    int? step,
    LogServiceStatus? status,
    List<ServiceKey>? selectedServices,
    DateTime? serviceDate,
    bool? dateInFuture,
    bool clearDateError = false,
    String? odometerText,
    int? parsedOdometerKm,
    bool clearParsedOdometerKm = false,
    OdometerInputError? odometerError,
    bool clearOdometerError = false,
    int? latestOdometerKm,
    DateTime? latestOdometerDate,
    OdometerConfirmationReason? pendingConfirmationReason,
    bool clearPendingConfirmation = false,
    String? confirmationMessage,
    int? confirmationLatestKm,
    bool? confirmLower,
    bool? confirmJump,
    OilSpecAnswer? oilSpecAnswer,
    String? notes,
    Failure? error,
    bool clearError = false,
    List<ServiceLogEntity>? savedLogs,
  }) {
    return LogServiceState(
      vehicleId: vehicleId ?? this.vehicleId,
      vehicleTitle: vehicleTitle ?? this.vehicleTitle,
      step: step ?? this.step,
      status: status ?? this.status,
      selectedServices: selectedServices ?? this.selectedServices,
      serviceDate: serviceDate ?? this.serviceDate,
      dateInFuture: clearDateError
          ? false
          : (dateInFuture ?? this.dateInFuture),
      odometerText: odometerText ?? this.odometerText,
      parsedOdometerKm: clearParsedOdometerKm
          ? null
          : (parsedOdometerKm ?? this.parsedOdometerKm),
      odometerError: clearOdometerError
          ? null
          : (odometerError ?? this.odometerError),
      latestOdometerKm: latestOdometerKm ?? this.latestOdometerKm,
      latestOdometerDate: latestOdometerDate ?? this.latestOdometerDate,
      pendingConfirmationReason: clearPendingConfirmation
          ? null
          : (pendingConfirmationReason ?? this.pendingConfirmationReason),
      confirmationMessage: clearPendingConfirmation
          ? null
          : (confirmationMessage ?? this.confirmationMessage),
      confirmationLatestKm: clearPendingConfirmation
          ? null
          : (confirmationLatestKm ?? this.confirmationLatestKm),
      confirmLower: confirmLower ?? this.confirmLower,
      confirmJump: confirmJump ?? this.confirmJump,
      oilSpecAnswer: oilSpecAnswer ?? this.oilSpecAnswer,
      notes: notes ?? this.notes,
      error: clearError ? null : (error ?? this.error),
      savedLogs: savedLogs ?? this.savedLogs,
    );
  }

  @override
  List<Object?> get props => [
    vehicleId,
    vehicleTitle,
    step,
    status,
    selectedServices,
    serviceDate,
    dateInFuture,
    odometerText,
    parsedOdometerKm,
    odometerError,
    latestOdometerKm,
    latestOdometerDate,
    pendingConfirmationReason,
    confirmationMessage,
    confirmationLatestKm,
    confirmLower,
    confirmJump,
    oilSpecAnswer,
    notes,
    error,
    savedLogs,
  ];
}
