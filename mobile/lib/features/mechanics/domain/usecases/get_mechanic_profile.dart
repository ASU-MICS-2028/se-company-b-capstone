import '../../../../core/result/result.dart';
import '../../../../core/usecase/usecase.dart';
import '../entities/mechanic_profile.dart';
import '../repositories/mechanics_repository.dart';

class GetMechanicProfile implements UseCase<MechanicProfile, String> {
  const GetMechanicProfile(this._repository);

  final MechanicsRepository _repository;

  @override
  Future<Result<MechanicProfile>> call(String mechanicId) =>
      _repository.getProfile(mechanicId);
}
