import 'dart:typed_data';

import '../../../../core/error/exceptions.dart';
import '../../../../core/network/api_client.dart';
import '../../domain/entities/vehicle_inputs.dart';
import '../models/vehicle_dto.dart';
import '../models/vehicle_model_dto.dart';
import '../models/vehicle_reminder_dto.dart';

abstract class VehiclesRemoteDataSource {
  Future<List<VehicleModelDto>> listVehicleModels({
    String? make,
    String? model,
  });

  Future<List<VehicleDto>> listVehicles();

  Future<VehicleDto> getVehicle(int id);

  Future<VehicleDto> createVehicle(CreateVehicleInput input);

  Future<VehicleDto> updateVehicle(int id, UpdateVehicleInput input);

  Future<void> deleteVehicle(int id);

  Future<List<VehicleReminderItemDto>> listVehicleReminders(int vehicleId);

  Future<VehicleDto> uploadPhoto(int id, Uint8List bytes);

  Future<Uint8List> getPhoto(int id);
}

class VehiclesRemoteDataSourceImpl implements VehiclesRemoteDataSource {
  const VehiclesRemoteDataSourceImpl(this._apiClient);

  final ApiClient _apiClient;

  @override
  Future<List<VehicleModelDto>> listVehicleModels({
    String? make,
    String? model,
  }) async {
    final query = <String, String>{
      if (make != null && make.isNotEmpty) 'make': make,
      if (model != null && model.isNotEmpty) 'model': model,
    };
    final items = await _apiClient.getList(
      '/api/v1/vehicle-models',
      queryParameters: query.isEmpty ? null : query,
    );
    return items
        .whereType<Map<String, dynamic>>()
        .map(VehicleModelDto.fromJson)
        .toList();
  }

  @override
  Future<List<VehicleDto>> listVehicles() async {
    final json = await _apiClient.getJson(
      '/api/v1/vehicles',
      authenticated: true,
    );
    final rawItems = json['items'];
    if (rawItems is! List<dynamic>) {
      return const [];
    }
    return rawItems
        .whereType<Map<String, dynamic>>()
        .map(VehicleDto.fromJson)
        .toList();
  }

  @override
  Future<VehicleDto> getVehicle(int id) async {
    final json = await _apiClient.getJson(
      '/api/v1/vehicles/$id',
      authenticated: true,
    );
    return VehicleDto.fromJson(json);
  }

  @override
  Future<VehicleDto> createVehicle(CreateVehicleInput input) async {
    final decoded = await _apiClient.postJson(
      '/api/v1/vehicles',
      body: VehicleDto.createToJson(input),
      authenticated: true,
    );
    if (decoded is Map<String, dynamic>) {
      return VehicleDto.fromJson(decoded);
    }
    throw const ApiException(
      statusCode: 500,
      code: 'invalid_response',
      message: 'Unexpected response from server',
    );
  }

  @override
  Future<VehicleDto> updateVehicle(int id, UpdateVehicleInput input) async {
    final json = await _apiClient.patchJson(
      '/api/v1/vehicles/$id',
      body: VehicleDto.updateToJson(input),
      authenticated: true,
    );
    return VehicleDto.fromJson(json);
  }

  @override
  Future<VehicleDto> uploadPhoto(int id, Uint8List bytes) async {
    // The server checks the image by its bytes; the type here is a hint.
    final json = await _apiClient.putBytes(
      '/api/v1/vehicles/$id/photo',
      body: bytes,
      contentType: 'image/jpeg',
      authenticated: true,
    );
    return VehicleDto.fromJson(json);
  }

  @override
  Future<Uint8List> getPhoto(int id) {
    return _apiClient.getBytes(
      '/api/v1/vehicles/$id/photo',
      authenticated: true,
    );
  }

  @override
  Future<void> deleteVehicle(int id) {
    return _apiClient.delete('/api/v1/vehicles/$id', authenticated: true);
  }

  @override
  Future<List<VehicleReminderItemDto>> listVehicleReminders(
    int vehicleId,
  ) async {
    final json = await _apiClient.getJson(
      '/api/v1/vehicles/$vehicleId/reminders',
      authenticated: true,
    );
    final rawItems = json['reminders'];
    if (rawItems is! List<dynamic>) {
      return const [];
    }
    return rawItems
        .whereType<Map<String, dynamic>>()
        .map(VehicleReminderItemDto.fromJson)
        .toList();
  }
}
