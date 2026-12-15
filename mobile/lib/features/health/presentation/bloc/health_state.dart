import 'package:equatable/equatable.dart';

import '../../domain/entities/health_entity.dart';

sealed class HealthState extends Equatable {
  const HealthState();

  @override
  List<Object?> get props => const [];
}

final class HealthInitial extends HealthState {
  const HealthInitial();
}

final class HealthLoading extends HealthState {
  const HealthLoading();
}

final class HealthLoaded extends HealthState {
  const HealthLoaded(this.health);

  final HealthEntity health;

  @override
  List<Object?> get props => [health];
}

final class HealthError extends HealthState {
  const HealthError(this.message);

  final String message;

  @override
  List<Object?> get props => [message];
}
