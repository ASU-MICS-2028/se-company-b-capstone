import '../../../../core/result/result.dart';
import '../../../../core/usecase/usecase.dart';
import '../entities/health_entity.dart';
import '../repositories/health_repository.dart';

class GetHealthStatus implements UseCase<HealthEntity, NoParams> {
  const GetHealthStatus(this._repository);

  final HealthRepository _repository;

  @override
  Future<Result<HealthEntity>> call([NoParams params = const NoParams()]) {
    return _repository.getHealthStatus();
  }
}
