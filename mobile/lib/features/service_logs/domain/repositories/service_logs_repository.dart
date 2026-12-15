import '../../../../core/result/result.dart';
import '../entities/odometer_reading_entity.dart';
import '../entities/service_log_entity.dart';
import '../entities/service_log_inputs.dart';

/// Repository contract for service history, logging, and odometer readings (ADR-006, ADR-007).
abstract interface class ServiceLogsRepository {
  /// Returns newest-first service history merged with local `pending` / `needsAttention` items.
  Future<Result<List<ServiceLogEntity>>> listServiceLogs(int vehicleId);

  /// Saves locally to SQLite first, then attempts immediate upload (ADR-007).
  Future<Result<SaveServiceLogOutcome>> saveServiceLog(
    int vehicleId,
    CreateServiceLogInput input,
  );

  /// Returns newest-first odometer readings for the vehicle.
  Future<Result<List<OdometerReadingEntity>>> listOdometerReadings(
    int vehicleId,
  );

  /// Saves an odometer reading locally first, then attempts immediate upload.
  Future<Result<SaveOdometerReadingOutcome>> saveOdometerReading(
    int vehicleId,
    CreateOdometerReadingInput input,
  );
}
