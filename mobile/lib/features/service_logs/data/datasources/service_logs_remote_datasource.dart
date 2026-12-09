import '../../../../core/error/exceptions.dart';
import '../../../../core/network/api_client.dart';
import '../models/odometer_reading_dto.dart';
import '../models/service_log_dto.dart';

abstract interface class ServiceLogsRemoteDataSource {
  Future<List<ServiceLogDto>> listServiceLogs(
    int vehicleId, {
    int page = 1,
    int pageSize = 50,
  });

  Future<List<ServiceLogDto>> createServiceLog(
    int vehicleId,
    Map<String, dynamic> payload,
  );

  Future<List<OdometerReadingDto>> listOdometerReadings(
    int vehicleId, {
    int page = 1,
    int pageSize = 50,
  });

  Future<OdometerReadingDto> createOdometerReading(
    int vehicleId,
    Map<String, dynamic> payload,
  );
}

class ServiceLogsRemoteDataSourceImpl implements ServiceLogsRemoteDataSource {
  ServiceLogsRemoteDataSourceImpl(this._client);

  final ApiClient _client;

  @override
  Future<List<ServiceLogDto>> listServiceLogs(
    int vehicleId, {
    int page = 1,
    int pageSize = 50,
  }) async {
    final json = await _client.getJson(
      '/api/v1/vehicles/$vehicleId/service-logs',
      queryParameters: {'page': '$page', 'page_size': '$pageSize'},
      authenticated: true,
    );
    final rawItems = (json['items'] as List<dynamic>?) ?? const [];
    return rawItems
        .whereType<Map<String, dynamic>>()
        .map((item) => ServiceLogDto.fromJson(item, vehicleId))
        .toList();
  }

  @override
  Future<List<ServiceLogDto>> createServiceLog(
    int vehicleId,
    Map<String, dynamic> payload,
  ) async {
    final decoded = await _client.postJson(
      '/api/v1/vehicles/$vehicleId/service-logs',
      body: payload,
      authenticated: true,
    );
    if (decoded is List<dynamic>) {
      return decoded
          .whereType<Map<String, dynamic>>()
          .map((item) => ServiceLogDto.fromJson(item, vehicleId))
          .toList();
    }
    throw const ApiException(
      statusCode: 201,
      code: 'invalid_response',
      message: 'Expected a list of saved service logs',
    );
  }

  @override
  Future<List<OdometerReadingDto>> listOdometerReadings(
    int vehicleId, {
    int page = 1,
    int pageSize = 50,
  }) async {
    final json = await _client.getJson(
      '/api/v1/vehicles/$vehicleId/odometer-readings',
      queryParameters: {'page': '$page', 'page_size': '$pageSize'},
      authenticated: true,
    );
    final rawItems = (json['items'] as List<dynamic>?) ?? const [];
    return rawItems
        .whereType<Map<String, dynamic>>()
        .map((item) => OdometerReadingDto.fromJson(item, vehicleId))
        .toList();
  }

  @override
  Future<OdometerReadingDto> createOdometerReading(
    int vehicleId,
    Map<String, dynamic> payload,
  ) async {
    final decoded = await _client.postJson(
      '/api/v1/vehicles/$vehicleId/odometer-readings',
      body: payload,
      authenticated: true,
    );
    if (decoded is Map<String, dynamic>) {
      return OdometerReadingDto.fromJson(decoded, vehicleId);
    }
    throw const ApiException(
      statusCode: 201,
      code: 'invalid_response',
      message: 'Expected a saved odometer reading object',
    );
  }
}
