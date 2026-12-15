import '../../../../core/result/result.dart';
import '../entities/vehicle_entity.dart';
import '../entities/vehicle_inputs.dart';
import '../entities/vehicle_model_entity.dart';
import '../entities/vehicle_reminder_summary.dart';

abstract class VehiclesRepository {
  Future<Result<List<VehicleModelEntity>>> listVehicleModels({
    String? make,
    String? model,
  });

  Future<Result<List<VehicleEntity>>> listVehicles();

  Future<Result<VehicleEntity>> getVehicle(int id);

  Future<Result<VehicleEntity>> createVehicle(CreateVehicleInput input);

  Future<Result<VehicleEntity>> updateVehicle(
    int id,
    UpdateVehicleInput input,
  );

  Future<Result<void>> deleteVehicle(int id);

  Future<Result<List<VehicleReminderItemEntity>>> listVehicleReminders(
    int vehicleId,
  );
}
