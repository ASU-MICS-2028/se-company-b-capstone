import '../../../../core/error/exceptions.dart';
import '../../../../core/error/failures.dart';
import '../../../../core/network/network_info.dart';
import '../../../../core/result/result.dart';
import '../../../../core/sync/local_sync_database.dart';
import '../../../../core/sync/sync_queue_item.dart';
import '../../../../core/sync/sync_queue_service.dart';
import '../../../../core/sync/sync_status.dart';
import '../../domain/entities/odometer_reading_entity.dart';
import '../../domain/entities/service_log_entity.dart';
import '../../domain/entities/service_log_inputs.dart';
import '../../domain/repositories/service_logs_repository.dart';
import '../datasources/service_logs_remote_datasource.dart';
import '../models/service_log_dto.dart';

/// Offline-first repository implementing ADR-007 & US-04.
///
/// Writes are saved as `pending` in SQLite first so nothing is lost on weak
/// signals or app kills, then immediately attempted against the API.
class ServiceLogsRepositoryImpl implements ServiceLogsRepository {
  ServiceLogsRepositoryImpl({
    required ServiceLogsRemoteDataSource remote,
    required LocalSyncStore localStore,
    required SyncQueueService syncQueue,
    required NetworkInfo networkInfo,
    DateTime Function()? clock,
  }) : _remote = remote,
       _localStore = localStore,
       _syncQueue = syncQueue,
       _networkInfo = networkInfo,
       _clock = clock ?? DateTime.now {
    _syncQueue.registerExecutor(
      SyncOperationType.serviceLog,
      _executeQueuedServiceLog,
    );
    _syncQueue.registerExecutor(
      SyncOperationType.odometerReading,
      _executeQueuedOdometerReading,
    );
  }

  final ServiceLogsRemoteDataSource _remote;
  final LocalSyncStore _localStore;
  final SyncQueueService _syncQueue;
  final NetworkInfo _networkInfo;
  final DateTime Function() _clock;

  Future<void> _executeQueuedServiceLog(SyncQueueItem item) async {
    final created = await _remote.createServiceLog(
      item.vehicleId,
      item.payloadMap,
    );
    await _localStore.upsertCachedServiceLogs(
      created.map((dto) => dto.toCacheRecord()).toList(),
    );
  }

  Future<void> _executeQueuedOdometerReading(SyncQueueItem item) async {
    await _remote.createOdometerReading(item.vehicleId, item.payloadMap);
  }

  @override
  Future<Result<List<ServiceLogEntity>>> listServiceLogs(int vehicleId) async {
    List<ServiceLogEntity> syncedLogs;

    try {
      final remoteLogs = await _remote.listServiceLogs(vehicleId);
      await _localStore.replaceCachedServiceLogs(
        vehicleId,
        remoteLogs.map((dto) => dto.toCacheRecord()).toList(),
      );
      syncedLogs = List<ServiceLogEntity>.from(remoteLogs);
    } on NetworkException {
      final cached = await _localStore.listCachedServiceLogs(vehicleId);
      syncedLogs = cached.map(ServiceLogDto.fromCacheRecord).toList();
    } on ApiException catch (e) {
      if (e.statusCode == 401) {
        return Err(AuthFailure(e.message, code: e.code));
      }
      final cached = await _localStore.listCachedServiceLogs(vehicleId);
      if (cached.isEmpty) {
        return Err(
          ServerFailure(e.message, code: e.code, statusCode: e.statusCode),
        );
      }
      syncedLogs = cached.map(ServiceLogDto.fromCacheRecord).toList();
    }

    final queuedItems = await _localStore.listQueueItems(
      vehicleId: vehicleId,
      statuses: const [SyncStatus.pending, SyncStatus.needsAttention],
    );
    final localLogs = queuedItems
        .where((item) => item.operationType == SyncOperationType.serviceLog)
        .expand(ServiceLogDto.fromQueueItem)
        .toList();

    final merged = <ServiceLogEntity>[...localLogs, ...syncedLogs]
      ..sort(_compareNewestFirst);
    return Success(List<ServiceLogEntity>.unmodifiable(merged));
  }

  @override
  Future<Result<SaveServiceLogOutcome>> saveServiceLog(
    int vehicleId,
    CreateServiceLogInput input,
  ) async {
    // ADR-007: save locally to SQLite first before attempting network upload.
    // Mark in-flight so concurrent `syncNow` triggers never duplicate this POST.
    final payload = input.toJson();
    final queued = await _syncQueue.enqueue(
      vehicleId: vehicleId,
      operationType: SyncOperationType.serviceLog,
      payload: payload,
      markInFlight: true,
    );

    try {
      final connected = await _networkInfo.isConnected;
      if (!connected) {
        return Success(
          SaveServiceLogOutcome(
            logs: ServiceLogDto.fromQueueItem(queued),
            savedOffline: true,
          ),
        );
      }

      final created = await _remote.createServiceLog(vehicleId, payload);
      await _localStore.upsertCachedServiceLogs(
        created.map((dto) => dto.toCacheRecord()).toList(),
      );
      await _syncQueue.markSynced(queued.clientId);
      return Success(
        SaveServiceLogOutcome(
          logs: List<ServiceLogEntity>.unmodifiable(created),
          savedOffline: false,
        ),
      );
    } on NetworkException {
      // Keep as `pending` in SQLite so SyncQueueService retries on reconnect.
      return Success(
        SaveServiceLogOutcome(
          logs: ServiceLogDto.fromQueueItem(queued),
          savedOffline: true,
        ),
      );
    } on ApiException catch (e) {
      // Drop the unconfirmed local row when the online form handles the server error inline.
      await _syncQueue.discard(queued.clientId);
      if (e.statusCode == 409) {
        final reason =
            OdometerConfirmationReason.fromCode(e.code) ??
            OdometerConfirmationReason.lowerThanLatest;
        return Success(
          SaveServiceLogOutcome(
            confirmationReason: reason,
            confirmationMessage: e.message,
            latestOdometerKm: _extractLatestKm(e.details),
          ),
        );
      }
      return Err(_mapApiError(e));
    } finally {
      _syncQueue.endInFlight(queued.clientId);
    }
  }

  @override
  Future<Result<List<OdometerReadingEntity>>> listOdometerReadings(
    int vehicleId,
  ) async {
    try {
      final readings = await _remote.listOdometerReadings(vehicleId);
      return Success(List<OdometerReadingEntity>.unmodifiable(readings));
    } on NetworkException catch (e) {
      return Err(NetworkFailure(e.message));
    } on ApiException catch (e) {
      return Err(_mapApiError(e));
    }
  }

  @override
  Future<Result<SaveOdometerReadingOutcome>> saveOdometerReading(
    int vehicleId,
    CreateOdometerReadingInput input,
  ) async {
    // Always stamp capture time (UTC) when enqueued so readings saved offline
    // preserve the time they were taken rather than the later sync time.
    final capturedAt = (input.readAt ?? _clock()).toUtc();
    final stampedInput = CreateOdometerReadingInput(
      odometerKm: input.odometerKm,
      readAt: capturedAt,
      confirmLower: input.confirmLower,
      confirmJump: input.confirmJump,
    );
    final payload = stampedInput.toJson();
    final queued = await _syncQueue.enqueue(
      vehicleId: vehicleId,
      operationType: SyncOperationType.odometerReading,
      payload: payload,
      markInFlight: true,
    );

    try {
      final connected = await _networkInfo.isConnected;
      if (!connected) {
        return Success(
          SaveOdometerReadingOutcome(
            reading: OdometerReadingEntity(
              clientId: queued.clientId,
              vehicleId: vehicleId,
              odometerKm: input.odometerKm,
              readAt: capturedAt,
              syncStatus: SyncStatus.pending,
            ),
            savedOffline: true,
          ),
        );
      }

      final created = await _remote.createOdometerReading(vehicleId, payload);
      await _syncQueue.markSynced(queued.clientId);
      return Success(
        SaveOdometerReadingOutcome(reading: created, savedOffline: false),
      );
    } on NetworkException {
      return Success(
        SaveOdometerReadingOutcome(
          reading: OdometerReadingEntity(
            clientId: queued.clientId,
            vehicleId: vehicleId,
            odometerKm: input.odometerKm,
            readAt: capturedAt,
            syncStatus: SyncStatus.pending,
          ),
          savedOffline: true,
        ),
      );
    } on ApiException catch (e) {
      await _syncQueue.discard(queued.clientId);
      if (e.statusCode == 409) {
        final reason =
            OdometerConfirmationReason.fromCode(e.code) ??
            OdometerConfirmationReason.lowerThanLatest;
        return Success(
          SaveOdometerReadingOutcome(
            confirmationReason: reason,
            confirmationMessage: e.message,
            latestOdometerKm: _extractLatestKm(e.details),
          ),
        );
      }
      return Err(_mapApiError(e));
    } finally {
      _syncQueue.endInFlight(queued.clientId);
    }
  }

  static int _compareNewestFirst(ServiceLogEntity a, ServiceLogEntity b) {
    final dateA = DateTime(
      a.serviceDate.year,
      a.serviceDate.month,
      a.serviceDate.day,
    );
    final dateB = DateTime(
      b.serviceDate.year,
      b.serviceDate.month,
      b.serviceDate.day,
    );
    final dateCmp = dateB.compareTo(dateA);
    if (dateCmp != 0) return dateCmp;

    final createdCmp = b.createdAt.compareTo(a.createdAt);
    if (createdCmp != 0) return createdCmp;

    return (b.id ?? 0).compareTo(a.id ?? 0);
  }

  static int? _extractLatestKm(Object? details) {
    if (details is Map<String, dynamic>) {
      final raw = details['latest_odometer_km'];
      if (raw is int) return raw;
      if (raw is num) return raw.round();
      if (raw is String) return double.tryParse(raw)?.round();
    }
    return null;
  }

  static Failure _mapApiError(ApiException e) {
    if (e.statusCode == 401) {
      return AuthFailure(e.message, code: e.code);
    }
    if (e.statusCode == 400 || e.statusCode == 422) {
      return ValidationFailure(e.message, code: e.code, details: e.details);
    }
    return ServerFailure(e.message, code: e.code, statusCode: e.statusCode);
  }
}
