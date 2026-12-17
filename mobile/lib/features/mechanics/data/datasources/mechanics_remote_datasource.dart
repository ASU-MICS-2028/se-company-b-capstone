import '../../../../core/network/api_client.dart';
import '../../domain/entities/mechanic_profile.dart';
import '../../domain/entities/my_request.dart';
import '../../domain/entities/search_query.dart';
import '../../domain/entities/search_results.dart';
import '../../domain/entities/service_category.dart';
import '../../domain/entities/service_request.dart';
import '../models/mechanics_models.dart';

abstract interface class MechanicsRemoteDataSource {
  Future<List<ServiceCategory>> fetchServiceCategories();

  Future<List<String>> fetchNeighbourhoods();

  Future<SearchResults> search(SearchQuery query);

  Future<MechanicProfile> fetchProfile(String mechanicId);

  Future<void> sendRequest(ServiceRequest request);

  Future<List<MyRequest>> fetchMyRequests();

  Future<MyRequest> cancelRequest(int requestId);
}

class MechanicsRemoteDataSourceImpl implements MechanicsRemoteDataSource {
  const MechanicsRemoteDataSourceImpl(this._apiClient);

  final ApiClient _apiClient;

  @override
  Future<List<ServiceCategory>> fetchServiceCategories() async {
    final list = await _apiClient.getList('/api/v1/service-categories');
    return list
        .map((e) => serviceCategoryFromJson(e as Map<String, dynamic>))
        .toList();
  }

  @override
  Future<List<String>> fetchNeighbourhoods() async {
    final list = await _apiClient.getList('/api/v1/neighbourhoods');
    return list
        .map((e) => (e as Map<String, dynamic>)['name'] as String)
        .toList();
  }

  @override
  Future<SearchResults> search(SearchQuery query) async {
    final json = await _apiClient.getJson(
      '/api/v1/mechanics/search',
      queryParameters: {
        'service': query.serviceId,
        // Exactly one origin. Three decimals (about 100 m) is plenty for
        // matching by the kilometre, and shares less.
        if (query.location case final at?) ...{
          'lat': at.lat.toStringAsFixed(3),
          'lng': at.lng.toStringAsFixed(3),
        } else
          'neighbourhood': query.neighbourhood,
        'radius_km': '${query.radiusKm}',
        if (query.includeUnavailable) 'include_unavailable': 'true',
      },
    );
    return searchResultsFromJson(json);
  }

  @override
  Future<MechanicProfile> fetchProfile(String mechanicId) async {
    final json = await _apiClient.getJson(
      '/api/v1/mechanics/${Uri.encodeComponent(mechanicId)}',
    );
    return mechanicProfileFromJson(json);
  }

  @override
  Future<void> sendRequest(ServiceRequest request) async {
    await _apiClient.postJson(
      '/api/v1/mechanics/${Uri.encodeComponent(request.mechanicId)}/requests',
      body: {
        'service': request.serviceId,
        'neighbourhood': ?request.neighbourhood,
      },
      authenticated: true,
    );
  }

  @override
  Future<List<MyRequest>> fetchMyRequests() async {
    final list = await _apiClient.getList(
      '/api/v1/me/requests',
      authenticated: true,
    );
    return list
        .map((e) => myRequestFromJson(e as Map<String, dynamic>))
        .toList();
  }

  @override
  Future<MyRequest> cancelRequest(int requestId) async {
    final json = await _apiClient.postJson(
      '/api/v1/me/requests/$requestId/cancel',
      body: const {},
      authenticated: true,
    );
    return myRequestFromJson(json as Map<String, dynamic>);
  }
}
