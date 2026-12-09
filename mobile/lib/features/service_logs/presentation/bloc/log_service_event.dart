import 'package:equatable/equatable.dart';

import '../../domain/entities/service_key.dart';
import 'log_service_state.dart';

sealed class LogServiceEvent extends Equatable {
  const LogServiceEvent();

  @override
  List<Object?> get props => [];
}

class LogServiceInitialized extends LogServiceEvent {
  const LogServiceInitialized({
    required this.vehicleId,
    required this.vehicleTitle,
    this.latestOdometerKm,
    this.latestOdometerDate,
  });

  final int vehicleId;
  final String vehicleTitle;
  final int? latestOdometerKm;
  final DateTime? latestOdometerDate;

  @override
  List<Object?> get props => [
    vehicleId,
    vehicleTitle,
    latestOdometerKm,
    latestOdometerDate,
  ];
}

class LogServiceKeyToggled extends LogServiceEvent {
  const LogServiceKeyToggled(this.serviceKey);

  final ServiceKey serviceKey;

  @override
  List<Object?> get props => [serviceKey];
}

class LogServiceStep1Submitted extends LogServiceEvent {
  const LogServiceStep1Submitted();
}

class LogServiceDateChanged extends LogServiceEvent {
  const LogServiceDateChanged(this.serviceDate);

  final DateTime serviceDate;

  @override
  List<Object?> get props => [serviceDate];
}

class LogServiceStep2Submitted extends LogServiceEvent {
  const LogServiceStep2Submitted();
}

class LogServiceOdometerChanged extends LogServiceEvent {
  const LogServiceOdometerChanged(this.rawText);

  final String rawText;

  @override
  List<Object?> get props => [rawText];
}

class LogServiceOdometerSkipped extends LogServiceEvent {
  const LogServiceOdometerSkipped();
}

class LogServiceStep3Submitted extends LogServiceEvent {
  const LogServiceStep3Submitted();
}

class LogServiceOdometerConfirmed extends LogServiceEvent {
  const LogServiceOdometerConfirmed();
}

class LogServiceOdometerConfirmationCleared extends LogServiceEvent {
  const LogServiceOdometerConfirmationCleared();
}

class LogServiceOilSpecChanged extends LogServiceEvent {
  const LogServiceOilSpecChanged(this.answer);

  final OilSpecAnswer answer;

  @override
  List<Object?> get props => [answer];
}

class LogServiceNotesChanged extends LogServiceEvent {
  const LogServiceNotesChanged(this.notes);

  final String notes;

  @override
  List<Object?> get props => [notes];
}

class LogServiceSubmitted extends LogServiceEvent {
  const LogServiceSubmitted();
}

class LogServiceStepBack extends LogServiceEvent {
  const LogServiceStepBack();
}
