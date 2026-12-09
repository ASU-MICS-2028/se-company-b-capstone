import 'package:autocare_mobile/core/error/exceptions.dart';
import 'package:autocare_mobile/core/error/failures.dart';
import 'package:autocare_mobile/core/result/result.dart';
import 'package:autocare_mobile/features/health/data/datasources/health_remote_datasource.dart';
import 'package:autocare_mobile/features/health/data/models/health_model.dart';
import 'package:autocare_mobile/features/health/data/repositories/health_repository_impl.dart';
import 'package:autocare_mobile/features/health/domain/entities/health_entity.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class _MockHealthRemoteDataSource extends Mock
    implements HealthRemoteDataSource {}

void main() {
  late _MockHealthRemoteDataSource dataSource;
  late HealthRepositoryImpl repository;

  setUp(() {
    dataSource = _MockHealthRemoteDataSource();
    repository = HealthRepositoryImpl(dataSource);
  });

  test('returns Success(HealthEntity) when remote call succeeds', () async {
    const model = HealthModel(status: 'ok', version: '0.1.0', db: 'ok');
    when(() => dataSource.fetchHealth()).thenAnswer((_) async => model);

    final result = await repository.getHealthStatus();

    expect(result, isA<Success<HealthEntity>>());
    expect((result as Success<HealthEntity>).value, model);
  });

  test('returns Err(NetworkFailure) on NetworkException', () async {
    when(
      () => dataSource.fetchHealth(),
    ).thenThrow(const NetworkException('offline'));

    final result = await repository.getHealthStatus();

    expect(result, isA<Err<HealthEntity>>());
    expect(
      (result as Err<HealthEntity>).failure,
      const NetworkFailure('offline'),
    );
  });

  test('returns Err(ServerFailure) on ApiException', () async {
    when(() => dataSource.fetchHealth()).thenThrow(
      const ApiException(
        statusCode: 503,
        code: 'db_unavailable',
        message: 'Database down',
      ),
    );

    final result = await repository.getHealthStatus();

    expect(result, isA<Err<HealthEntity>>());
    expect(
      (result as Err<HealthEntity>).failure,
      const ServerFailure(
        'Database down',
        code: 'db_unavailable',
        statusCode: 503,
      ),
    );
  });
}
