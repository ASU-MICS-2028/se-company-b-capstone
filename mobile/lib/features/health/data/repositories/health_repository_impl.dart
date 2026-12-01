import '../../../../core/error/exceptions.dart';
import '../../../../core/error/failures.dart';
import '../../../../core/result/result.dart';
import '../../domain/entities/health_entity.dart';
import '../../domain/repositories/health_repository.dart';
import '../datasources/health_remote_datasource.dart';

class HealthRepositoryImpl implements HealthRepository {
  const HealthRepositoryImpl(this._remoteDataSource);

  final HealthRemoteDataSource _remoteDataSource;

  @override
  Future<Result<HealthEntity>> getHealthStatus() async {
    try {
      final model = await _remoteDataSource.fetchHealth();
      return Success(model);
    } on NetworkException catch (e) {
      return Err(NetworkFailure(e.message));
    } on ApiException catch (e) {
      return Err(
        ServerFailure(e.message, code: e.code, statusCode: e.statusCode),
      );
    }
  }
}
