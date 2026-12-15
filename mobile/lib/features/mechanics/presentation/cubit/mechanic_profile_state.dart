import 'package:equatable/equatable.dart';

import '../../domain/entities/mechanic_profile.dart';

sealed class MechanicProfileState extends Equatable {
  const MechanicProfileState();

  @override
  List<Object?> get props => [];
}

final class MechanicProfileLoading extends MechanicProfileState {
  const MechanicProfileLoading();
}

/// F7, or F10 when availability is unknown.
final class MechanicProfileLoaded extends MechanicProfileState {
  const MechanicProfileLoaded(this.profile);

  final MechanicProfile profile;

  @override
  List<Object?> get props => [profile];
}

/// F9: missing, suspended or unpublished (404). Not retryable.
final class MechanicProfileNotAvailable extends MechanicProfileState {
  const MechanicProfileNotAvailable();
}

/// Network or server trouble. Retryable.
final class MechanicProfileError extends MechanicProfileState {
  const MechanicProfileError(this.message);

  final String message;

  @override
  List<Object?> get props => [message];
}
