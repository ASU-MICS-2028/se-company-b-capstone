import '../../../../core/error/exceptions.dart';
import '../../../../core/error/failures.dart';
import '../../../../core/result/result.dart';
import '../../domain/entities/mechanic_profile.dart';
import '../../domain/entities/my_request.dart';
import '../../domain/entities/search_query.dart';
import '../../domain/entities/search_results.dart';
import '../../domain/entities/service_category.dart';
import '../../domain/entities/service_request.dart';
import '../../domain/repositories/mechanics_repository.dart';
import '../datasources/mechanics_remote_datasource.dart';

class MechanicsRepositoryImpl implements MechanicsRepository {
  const MechanicsRepositoryImpl(this._remote);

  final MechanicsRemoteDataSource _remote;

  @override
  Future<Result<List<ServiceCategory>>> getServiceCategories() =>
      _guard(_remote.fetchServiceCategories);

  @override
  Future<Result<List<String>>> getNeighbourhoods() =>
      _guard(_remote.fetchNeighbourhoods);

  @override
  Future<Result<SearchResults>> search(SearchQuery query) =>
      _guard(() => _remote.search(query));

  @override
  Future<Result<MechanicProfile>> getProfile(String mechanicId) =>
      _guard(() => _remote.fetchProfile(mechanicId));

  @override
  Future<Result<void>> requestService(ServiceRequest request) =>
      _guard(() => _remote.sendRequest(request));

  @override
  Future<Result<List<MyRequest>>> getMyRequests() =>
      _guard(_remote.fetchMyRequests);

  @override
  Future<Result<MyRequest>> cancelRequest(int requestId) =>
      _guard(() => _remote.cancelRequest(requestId));

  /// Turns transport exceptions into domain failures, like the health slice.
  Future<Result<T>> _guard<T>(Future<T> Function() call) async {
    try {
      return Success(await call());
    } on NetworkException catch (e) {
      return Err(NetworkFailure(e.message));
    } on ApiException catch (e) {
      // 400s carry a domain code (unknown_neighbourhood, unsupported_service).
      if (e.statusCode == 400 || e.statusCode == 422) {
        return Err(
          ValidationFailure(e.message, code: e.code, details: e.details),
        );
      }
      return Err(
        ServerFailure(e.message, code: e.code, statusCode: e.statusCode),
      );
    }
  }
}
