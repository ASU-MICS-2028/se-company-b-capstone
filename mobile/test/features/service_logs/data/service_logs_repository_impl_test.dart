import 'dart:async';

import 'package:autocare_mobile/core/error/exceptions.dart';
import 'package:autocare_mobile/core/network/network_info.dart';
import 'package:autocare_mobile/core/result/result.dart';
import 'package:autocare_mobile/core/sync/local_sync_database.dart';
import 'package:autocare_mobile/core/sync/sync_queue_service.dart';
import 'package:autocare_mobile/core/sync/sync_status.dart';
import 'package:autocare_mobile/features/service_logs/data/datasources/service_logs_remote_datasource.dart';
import 'package:autocare_mobile/features/service_logs/data/models/odometer_reading_dto.dart';
import 'package:autocare_mobile/features/service_logs/data/models/service_log_dto.dart';
import 'package:autocare_mobile/features/service_logs/data/repositories/service_logs_repository_impl.dart';
import 'package:autocare_mobile/features/service_logs/domain/entities/service_key.dart';
import 'package:autocare_mobile/features/service_logs/domain/entities/service_log_inputs.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class _MockRemote extends Mock implements ServiceLogsRemoteDataSource {}

class _FakeNetwork implements NetworkInfo {
  _FakeNetwork({this.connected = true});
  bool connected;

  @override
  Future<bool> get isConnected async => connected;

  @override
  Stream<bool> get onStatusChanged => const Stream<bool>.empty();
}

void main() {
  late _MockRemote remote;
  late InMemoryLocalSyncStore store;
  late _FakeNetwork network;
  late SyncQueueService syncQueue;
  late ServiceLogsRepositoryImpl repository;

  setUp(() {
    remote = _MockRemote();
    store = InMemoryLocalSyncStore();
    network = _FakeNetwork(connected: true);
    syncQueue = SyncQueueService(
      store: store,
      networkInfo: network,
      startConnectivityListener: false,
    );
    repository = ServiceLogsRepositoryImpl(
      remote: remote,
      localStore: store,
      syncQueue: syncQueue,
      networkInfo: network,
    );
  });

  tearDown(() async {
    await syncQueue.dispose();
  });

  test('saveServiceLog online saves to API, caches, and marks synced', () async {
    when(() => remote.createServiceLog(10, any())).thenAnswer(
      (_) async => [
        ServiceLogDto(
          id: 99,
          vehicleId: 10,
          serviceKey: ServiceKey.engineOilAndFilter,
          serviceDate: DateTime(2026, 11, 27),
          odometerKm: 53400,
          oilMeetsSpec: true,
          createdAt: DateTime.utc(2026, 11, 27, 12),
        ),
      ],
    );

    final result = await repository.saveServiceLog(
      10,
      CreateServiceLogInput(
        serviceKeys: const [ServiceKey.engineOilAndFilter],
        serviceDate: DateTime(2026, 11, 27),
        odometerKm: 53400,
        oilMeetsSpec: true,
      ),
    );

    expect(result, isA<Success<SaveServiceLogOutcome>>());
    final outcome = (result as Success<SaveServiceLogOutcome>).value;
    expect(outcome.savedOffline, isFalse);
    expect(outcome.logs.single.id, 99);
    expect(syncQueue.currentSnapshot.pendingCount, 0);

    final cached = await store.listCachedServiceLogs(10);
    expect(cached.single.serverId, 99);
  });

  test(
    'saveServiceLog offline stores pending locally and merges newest-first in history',
    () async {
      // Seed one older synced service log in cache.
      when(() => remote.listServiceLogs(10)).thenAnswer(
        (_) async => [
          ServiceLogDto(
            id: 1,
            vehicleId: 10,
            serviceKey: ServiceKey.engineOilAndFilter,
            serviceDate: DateTime(2026, 6, 1),
            odometerKm: 40000,
            createdAt: DateTime.utc(2026, 6, 1, 9),
          ),
        ],
      );
      await repository.listServiceLogs(10);

      // Go offline and log a newer service.
      network.connected = false;
      when(() => remote.listServiceLogs(10)).thenThrow(
        const NetworkException('Offline'),
      );

      final saveRes = await repository.saveServiceLog(
        10,
        CreateServiceLogInput(
          serviceKeys: const [ServiceKey.tyreRotation],
          serviceDate: DateTime(2026, 11, 27),
          odometerKm: 53400,
        ),
      );

      final outcome = (saveRes as Success<SaveServiceLogOutcome>).value;
      expect(outcome.savedOffline, isTrue);
      expect(syncQueue.currentSnapshot.pendingCount, 1);

      final historyRes = await repository.listServiceLogs(10);
      final logs = (historyRes as Success).value;
      expect(logs, hasLength(2));
      // Newest first (AT-US04-1)
      expect(logs.first.serviceKey, ServiceKey.tyreRotation);
      expect(logs.first.syncStatus, SyncStatus.pending);
      expect(logs.last.serviceKey, ServiceKey.engineOilAndFilter);
      expect(logs.last.syncStatus, SyncStatus.synced);
    },
  );

  test(
    'saveServiceLog returns confirmation outcome on server 409 without leaving stuck pending row',
    () async {
      when(() => remote.createServiceLog(10, any())).thenThrow(
        const ApiException(
          statusCode: 409,
          code: 'odometer_lower_than_latest',
          message: 'This mileage is lower than the previous reading. Is it correct?',
          details: {'latest_odometer_km': 53000},
        ),
      );

      final res = await repository.saveServiceLog(
        10,
        CreateServiceLogInput(
          serviceKeys: const [ServiceKey.brakeInspection],
          serviceDate: DateTime(2026, 11, 27),
          odometerKm: 45000,
        ),
      );

      final outcome = (res as Success<SaveServiceLogOutcome>).value;
      expect(outcome.needsConfirmation, isTrue);
      expect(
        outcome.confirmationReason,
        OdometerConfirmationReason.lowerThanLatest,
      );
      expect(outcome.latestOdometerKm, 53000);
      expect(syncQueue.currentSnapshot.pendingCount, 0);
    },
  );

  test(
    'saveOdometerReading offline stamps capture time read_at and sends original timestamp on later sync',
    () async {
      final monday = DateTime.utc(2026, 12, 7, 9, 15, 0);
      var now = monday;
      final clockedQueue = SyncQueueService(
        store: store,
        networkInfo: network,
        clock: () => now,
        startConnectivityListener: false,
      );
      final clockedRepo = ServiceLogsRepositoryImpl(
        remote: remote,
        localStore: store,
        syncQueue: clockedQueue,
        networkInfo: network,
        clock: () => now,
      );

      // Monday: offline reading taken with no explicit readAt passed by caller.
      network.connected = false;
      final saveRes = await clockedRepo.saveOdometerReading(
        10,
        const CreateOdometerReadingInput(odometerKm: 53400),
      );
      final outcome = (saveRes as Success<SaveOdometerReadingOutcome>).value;
      expect(outcome.savedOffline, isTrue);
      expect(outcome.reading?.readAt, monday);

      // Thursday: connectivity returns and queue syncs.
      now = DateTime.utc(2026, 12, 10, 14, 0, 0);
      network.connected = true;
      Map<String, dynamic>? sentPayload;
      when(() => remote.createOdometerReading(10, any())).thenAnswer((inv) async {
        sentPayload = inv.positionalArguments[1] as Map<String, dynamic>;
        return OdometerReadingDto(
          id: 55,
          vehicleId: 10,
          odometerKm: 53400,
          readAt: monday,
        );
      });

      final syncedCount = await clockedQueue.syncNow(ignoreBackoff: true);
      expect(syncedCount, 1);
      expect(sentPayload?['read_at'], monday.toIso8601String());
      await clockedQueue.dispose();
    },
  );

  test(
    'concurrent syncNow skips an in-flight online saveServiceLog so it is never posted twice',
    () async {
      final completer = Completer<List<ServiceLogDto>>();
      var postCount = 0;
      when(() => remote.createServiceLog(10, any())).thenAnswer((_) {
        postCount++;
        return completer.future;
      });

      // Start online save — item is persisted as pending and marked in-flight.
      final saveFuture = repository.saveServiceLog(
        10,
        CreateServiceLogInput(
          serviceKeys: const [ServiceKey.engineOilAndFilter],
          serviceDate: DateTime(2026, 12, 7),
          odometerKm: 53400,
          oilMeetsSpec: true,
        ),
      );

      // Yield so saveServiceLog finishes enqueueing and hits the in-flight POST.
      await Future<void>.delayed(Duration.zero);
      expect(postCount, 1);

      // Trigger syncNow while the direct POST is still waiting on the server.
      final concurrentSynced = await syncQueue.syncNow(ignoreBackoff: true);
      expect(concurrentSynced, 0);
      expect(postCount, 1);

      // Complete the original POST and verify only 1 POST ever occurred.
      completer.complete([
        ServiceLogDto(
          id: 101,
          vehicleId: 10,
          serviceKey: ServiceKey.engineOilAndFilter,
          serviceDate: DateTime(2026, 12, 7),
          odometerKm: 53400,
          oilMeetsSpec: true,
          createdAt: DateTime.utc(2026, 12, 7, 10),
        ),
      ]);
      final res = await saveFuture;
      expect(res, isA<Success<SaveServiceLogOutcome>>());
      expect(postCount, 1);
      expect(syncQueue.currentSnapshot.pendingCount, 0);
    },
  );
}
