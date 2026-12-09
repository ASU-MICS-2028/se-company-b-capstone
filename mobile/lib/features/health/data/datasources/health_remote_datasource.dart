import '../../../../core/network/api_client.dart';
import '../models/health_model.dart';

abstract interface class HealthRemoteDataSource {
  Future<HealthModel> fetchHealth();
}

class HealthRemoteDataSourceImpl implements HealthRemoteDataSource {
  const HealthRemoteDataSourceImpl(this._apiClient);

  final ApiClient _apiClient;

  @override
  Future<HealthModel> fetchHealth() async {
    final json = await _apiClient.getJson('/api/health');
    return HealthModel.fromJson(json);
  }
}
