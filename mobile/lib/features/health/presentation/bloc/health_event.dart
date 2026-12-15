import 'package:equatable/equatable.dart';

sealed class HealthEvent extends Equatable {
  const HealthEvent();

  @override
  List<Object?> get props => const [];
}

final class HealthCheckRequested extends HealthEvent {
  const HealthCheckRequested();
}
