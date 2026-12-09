import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/result/result.dart';
import '../../domain/usecases/get_health_status.dart';
import 'health_event.dart';
import 'health_state.dart';

class HealthBloc extends Bloc<HealthEvent, HealthState> {
  HealthBloc({required GetHealthStatus getHealthStatus})
    : _getHealthStatus = getHealthStatus,
      super(const HealthInitial()) {
    on<HealthCheckRequested>(_onHealthCheckRequested);
  }

  final GetHealthStatus _getHealthStatus;

  Future<void> _onHealthCheckRequested(
    HealthCheckRequested event,
    Emitter<HealthState> emit,
  ) async {
    emit(const HealthLoading());
    final result = await _getHealthStatus();
    switch (result) {
      case Success(:final value):
        emit(HealthLoaded(value));
      case Err(:final failure):
        emit(HealthError(failure.message));
    }
  }
}
