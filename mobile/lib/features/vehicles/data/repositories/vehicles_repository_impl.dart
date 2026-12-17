import 'dart:typed_data';

import '../../../../core/error/exceptions.dart';
import '../../../../core/error/failures.dart';
import '../../../../core/result/result.dart';
import '../../domain/entities/vehicle_entity.dart';
import '../../domain/entities/vehicle_inputs.dart';
import '../../domain/entities/vehicle_model_entity.dart';
import '../../domain/entities/vehicle_reminder_summary.dart';
import '../../domain/repositories/vehicles_repository.dart';
import '../datasources/vehicles_remote_datasource.dart';

class VehiclesRepositoryImpl implements VehiclesRepository {
  const VehiclesRepositoryImpl(this._remote);

  final VehiclesRemoteDataSource _remote;

  @override
  Future<Result<List<VehicleModelEntity>>> listVehicleModels({
    String? make,
    String? model,
  }) => _guard(
    () async => List<VehicleModelEntity>.unmodifiable(
      await _remote.listVehicleModels(make: make, model: model),
    ),
  );

  @override
  Future<Result<List<VehicleEntity>>> listVehicles() => _guard(
    () async => List<VehicleEntity>.unmodifiable(await _remote.listVehicles()),
  );

  @override
  Future<Result<VehicleEntity>> getVehicle(int id) =>
      _guard(() => _remote.getVehicle(id));

  @override
  Future<Result<VehicleEntity>> createVehicle(CreateVehicleInput input) =>
      _guard(() => _remote.createVehicle(input));

  @override
  Future<Result<VehicleEntity>> updateVehicle(
    int id,
    UpdateVehicleInput input,
  ) => _guard(() => _remote.updateVehicle(id, input));

  @override
  Future<Result<void>> deleteVehicle(int id) =>
      _guard(() => _remote.deleteVehicle(id));

  @override
  Future<Result<List<VehicleReminderItemEntity>>> listVehicleReminders(
    int vehicleId,
  ) => _guard(
    () async => List<VehicleReminderItemEntity>.unmodifiable(
      await _remote.listVehicleReminders(vehicleId),
    ),
  );

  @override
  Future<Result<VehicleEntity>> uploadPhoto(int id, Uint8List bytes) =>
      _guard(() => _remote.uploadPhoto(id, bytes));

  @override
  Future<Result<Uint8List>> getPhoto(int id) =>
      _guard(() => _remote.getPhoto(id));

  Future<Result<T>> _guard<T>(Future<T> Function() action) async {
    try {
      return Success(await action());
    } on NetworkException catch (e) {
      return Err(NetworkFailure(e.message));
    } on ApiException catch (e) {
      return Err(_mapApiException(e));
    }
  }

  Failure _mapApiException(ApiException e) {
    if (e.statusCode == 401) {
      return AuthFailure(e.message, code: e.code);
    }
    if (e.statusCode == 400 || e.statusCode == 409 || e.statusCode == 422) {
      return ValidationFailure(e.message, code: e.code, details: e.details);
    }
    return ServerFailure(e.message, code: e.code, statusCode: e.statusCode);
  }
}
