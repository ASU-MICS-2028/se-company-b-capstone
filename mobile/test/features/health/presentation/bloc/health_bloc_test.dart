import 'package:autocare_mobile/core/error/failures.dart';
import 'package:autocare_mobile/core/result/result.dart';
import 'package:autocare_mobile/features/health/domain/entities/health_entity.dart';
import 'package:autocare_mobile/features/health/domain/usecases/get_health_status.dart';
import 'package:autocare_mobile/features/health/presentation/bloc/health_bloc.dart';
import 'package:autocare_mobile/features/health/presentation/bloc/health_event.dart';
import 'package:autocare_mobile/features/health/presentation/bloc/health_state.dart';
import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class _MockGetHealthStatus extends Mock implements GetHealthStatus {}

void main() {
  late _MockGetHealthStatus getHealthStatus;

  const sampleHealth = HealthEntity(status: 'ok', version: '0.1.0', db: 'ok');

  setUp(() {
    getHealthStatus = _MockGetHealthStatus();
  });

  blocTest<HealthBloc, HealthState>(
    'emits [HealthLoading, HealthLoaded] when HealthCheckRequested succeeds',
    build: () {
      when(
        () => getHealthStatus(),
      ).thenAnswer((_) async => const Success(sampleHealth));
      return HealthBloc(getHealthStatus: getHealthStatus);
    },
    act: (bloc) => bloc.add(const HealthCheckRequested()),
    expect: () => const [HealthLoading(), HealthLoaded(sampleHealth)],
  );

  blocTest<HealthBloc, HealthState>(
    'emits [HealthLoading, HealthError] when HealthCheckRequested fails',
    build: () {
      when(
        () => getHealthStatus(),
      ).thenAnswer((_) async => const Err(NetworkFailure('offline')));
      return HealthBloc(getHealthStatus: getHealthStatus);
    },
    act: (bloc) => bloc.add(const HealthCheckRequested()),
    expect: () => const [HealthLoading(), HealthError('offline')],
  );
}
