import '../../../../core/result/result.dart';
import '../../../../core/usecase/usecase.dart';
import '../entities/service_request.dart';
import '../repositories/mechanics_repository.dart';

class RequestService implements UseCase<void, ServiceRequest> {
  const RequestService(this._repository);

  final MechanicsRepository _repository;

  @override
  Future<Result<void>> call(ServiceRequest request) =>
      _repository.requestService(request);
}
