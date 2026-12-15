import '../../../../core/result/result.dart';
import '../entities/health_entity.dart';

abstract interface class HealthRepository {
  Future<Result<HealthEntity>> getHealthStatus();
}
