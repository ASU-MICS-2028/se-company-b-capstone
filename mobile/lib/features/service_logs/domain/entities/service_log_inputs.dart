import 'package:equatable/equatable.dart';

import 'odometer_reading_entity.dart';
import 'service_key.dart';
import 'service_log_entity.dart';

/// Reason the server or validator requires explicit driver confirmation (D-001/D-002).
enum OdometerConfirmationReason {
  lowerThanLatest('odometer_lower_than_latest'),
  unusualJump('odometer_jump_unusual');

  const OdometerConfirmationReason(this.code);

  final String code;

  static OdometerConfirmationReason? fromCode(String? code) {
    return switch (code) {
      'odometer_lower_than_latest' =>
        OdometerConfirmationReason.lowerThanLatest,
      'odometer_jump_unusual' => OdometerConfirmationReason.unusualJump,
      _ => null,
    };
  }
}

/// Input payload for `POST /api/v1/vehicles/{id}/service-logs`.
class CreateServiceLogInput extends Equatable {
  const CreateServiceLogInput({
    required this.serviceKeys,
    required this.serviceDate,
    this.odometerKm,
    this.confirmLower = false,
    this.confirmJump = false,
    this.oilMeetsSpec,
    this.minderResetOn,
    this.notes,
  });

  final List<ServiceKey> serviceKeys;
  final DateTime serviceDate;
  final int? odometerKm;
  final bool confirmLower;
  final bool confirmJump;
  final bool? oilMeetsSpec;
  final DateTime? minderResetOn;
  final String? notes;

  bool get includesOilService => serviceKeys.any((k) => k.isOilService);

  String get serviceDateIso => _formatIsoDate(serviceDate);

  Map<String, dynamic> toJson() {
    final trimmedNotes = notes?.trim();
    return <String, dynamic>{
      'service_keys': serviceKeys.map((k) => k.wire).toList(),
      'service_date': serviceDateIso,
      if (odometerKm != null) 'odometer_km': odometerKm,
      'confirm_lower': confirmLower,
      'confirm_jump': confirmJump,
      if (oilMeetsSpec != null) 'oil_meets_spec': oilMeetsSpec,
      if (minderResetOn != null)
        'minder_reset_on': _formatIsoDate(minderResetOn!),
      if (trimmedNotes != null && trimmedNotes.isNotEmpty)
        'notes': trimmedNotes,
    };
  }

  static String _formatIsoDate(DateTime date) {
    final y = date.year.toString().padLeft(4, '0');
    final m = date.month.toString().padLeft(2, '0');
    final d = date.day.toString().padLeft(2, '0');
    return '$y-$m-$d';
  }

  @override
  List<Object?> get props => [
    serviceKeys,
    serviceDate,
    odometerKm,
    confirmLower,
    confirmJump,
    oilMeetsSpec,
    minderResetOn,
    notes,
  ];
}

/// Outcome of saving a service log through the offline-first repository.
class SaveServiceLogOutcome extends Equatable {
  const SaveServiceLogOutcome({
    this.logs = const [],
    this.savedOffline = false,
    this.confirmationReason,
    this.confirmationMessage,
    this.latestOdometerKm,
  });

  final List<ServiceLogEntity> logs;
  final bool savedOffline;
  final OdometerConfirmationReason? confirmationReason;
  final String? confirmationMessage;
  final int? latestOdometerKm;

  bool get needsConfirmation => confirmationReason != null;

  @override
  List<Object?> get props => [
    logs,
    savedOffline,
    confirmationReason,
    confirmationMessage,
    latestOdometerKm,
  ];
}

/// Input payload for `POST /api/v1/vehicles/{id}/odometer-readings`.
class CreateOdometerReadingInput extends Equatable {
  const CreateOdometerReadingInput({
    required this.odometerKm,
    this.readAt,
    this.confirmLower = false,
    this.confirmJump = false,
  });

  final int odometerKm;
  final DateTime? readAt;
  final bool confirmLower;
  final bool confirmJump;

  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'odometer_km': odometerKm,
      if (readAt != null) 'read_at': readAt!.toUtc().toIso8601String(),
      'confirm_lower': confirmLower,
      'confirm_jump': confirmJump,
    };
  }

  @override
  List<Object?> get props => [odometerKm, readAt, confirmLower, confirmJump];
}

/// Outcome of saving a standalone odometer reading through the offline-first repository.
class SaveOdometerReadingOutcome extends Equatable {
  const SaveOdometerReadingOutcome({
    this.reading,
    this.savedOffline = false,
    this.confirmationReason,
    this.confirmationMessage,
    this.latestOdometerKm,
  });

  final OdometerReadingEntity? reading;
  final bool savedOffline;
  final OdometerConfirmationReason? confirmationReason;
  final String? confirmationMessage;
  final int? latestOdometerKm;

  bool get needsConfirmation => confirmationReason != null;

  @override
  List<Object?> get props => [
    reading,
    savedOffline,
    confirmationReason,
    confirmationMessage,
    latestOdometerKm,
  ];
}
