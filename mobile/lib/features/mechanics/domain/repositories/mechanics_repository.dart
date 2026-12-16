import '../../../../core/result/result.dart';
import '../entities/mechanic_profile.dart';
import '../entities/my_request.dart';
import '../entities/search_query.dart';
import '../entities/search_results.dart';
import '../entities/service_category.dart';
import '../entities/service_request.dart';

abstract interface class MechanicsRepository {
  Future<Result<List<ServiceCategory>>> getServiceCategories();

  Future<Result<List<String>>> getNeighbourhoods();

  Future<Result<SearchResults>> search(SearchQuery query);

  /// 404 comes back as a [ServerFailure] with statusCode 404 (F9).
  Future<Result<MechanicProfile>> getProfile(String mechanicId);

  /// F11 · Send request (#216). 409 comes back as a [ServerFailure] with
  /// code `request_pending` or `listing_paused`.
  Future<Result<void>> requestService(ServiceRequest request);

  /// The driver's own requests, newest first.
  Future<Result<List<MyRequest>>> getMyRequests();

  /// Only while pending; 409 `request_closed` once answered.
  Future<Result<MyRequest>> cancelRequest(int requestId);
}
