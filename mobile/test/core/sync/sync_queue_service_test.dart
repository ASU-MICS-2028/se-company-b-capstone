import 'dart:async';

import 'package:autocare_mobile/core/error/exceptions.dart';
import 'package:autocare_mobile/core/network/network_info.dart';
import 'package:autocare_mobile/core/sync/local_sync_database.dart';
import 'package:autocare_mobile/core/sync/sync_queue_item.dart';
import 'package:autocare_mobile/core/sync/sync_queue_service.dart';
import 'package:autocare_mobile/core/sync/sync_status.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

class _FakeNetworkInfo implements NetworkInfo {
  _FakeNetworkInfo({this.connected = true});

  bool connected;
  final StreamController<bool> _controller = StreamController<bool>.broadcast();

  void emitConnected(bool value) {
    connected = value;
    _controller.add(value);
  }

  @override
  Future<bool> get isConnected async => connected;

  @override
  Stream<bool> get onStatusChanged => _controller.stream;

  Future<void> dispose() => _controller.close();
}

void main() {
  sqfliteFfiInit();

  late SqliteLocalSyncStore store;
  late _FakeNetworkInfo network;
  late DateTime currentTime;
  late SyncQueueService service;

  setUp(() {
    currentTime = DateTime.utc(2026, 12, 7, 10, 0, 0);
    store = SqliteLocalSyncStore(
      databaseFactoryOverride: databaseFactoryFfi,
      databasePathOverride: inMemoryDatabasePath,
    );
    network = _FakeNetworkInfo(connected: true);
    service = SyncQueueService(
      store: store,
      networkInfo: network,
      clock: () => currentTime,
    );
  });

  tearDown(() async {
    await service.dispose();
    await store.close();
    await network.dispose();
  });

  test('persists pending record in SQLite and syncs it on syncNow', () async {
    final executed = <SyncQueueItem>[];
    service.registerExecutor(SyncOperationType.serviceLog, (item) async {
      executed.add(item);
    });

    final item = await service.enqueue(
      vehicleId: 7,
      operationType: SyncOperationType.serviceLog,
      payload: {
        'service_keys': ['engine_oil_and_filter'],
        'service_date': '2026-11-27',
        'odometer_km': 53400,
      },
    );

    expect(service.currentSnapshot.pendingCount, 1);

    final syncedCount = await service.syncNow();
    expect(syncedCount, 1);
    expect(executed, hasLength(1));
    expect(executed.first.clientId, item.clientId);
    expect(service.currentSnapshot.pendingCount, 0);

    final persisted = await store.getQueueItem(item.clientId);
    expect(persisted?.status, SyncStatus.synced);
  });

  test(
    'applies exponential backoff on network errors and syncs when connectivity returns',
    () async {
      var attempts = 0;
      service.registerExecutor(SyncOperationType.serviceLog, (_) async {
        attempts++;
        if (attempts == 1) {
          throw const NetworkException('Weak signal');
        }
      });

      final item = await service.enqueue(
        vehicleId: 7,
        operationType: SyncOperationType.serviceLog,
        payload: {'service_keys': ['tyre_rotation'], 'service_date': '2026-11-27'},
      );

      // First attempt fails with NetworkException -> stays pending with 5 s backoff.
      expect(await service.syncNow(), 0);
      final afterFail = await store.getQueueItem(item.clientId);
      expect(afterFail?.status, SyncStatus.pending);
      expect(afterFail?.retryCount, 1);
      expect(
        afterFail?.nextAttemptAt,
        currentTime.add(const Duration(seconds: 5)),
      );

      // Immediate retry without ignoreBackoff is skipped while in backoff window.
      expect(await service.syncNow(), 0);
      expect(attempts, 1);

      // Connectivity restoration triggers immediate sync ignoring backoff.
      network.emitConnected(true);
      await Future<void>.delayed(const Duration(milliseconds: 50));

      expect(attempts, 2);
      final afterReconnect = await store.getQueueItem(item.clientId);
      expect(afterReconnect?.status, SyncStatus.synced);
    },
  );

  test(
    'surfaces server 409 rejection as needsAttention and resolves via confirmConflict',
    () async {
      final payloads = <Map<String, dynamic>>[];
      service.registerExecutor(SyncOperationType.serviceLog, (item) async {
        payloads.add(item.payloadMap);
        if (item.payloadMap['confirm_lower'] != true) {
          throw const ApiException(
            statusCode: 409,
            code: 'odometer_lower_than_latest',
            message: 'This mileage is lower than the previous reading. Is it correct?',
            details: {'latest_odometer_km': 53000},
          );
        }
      });

      final item = await service.enqueue(
        vehicleId: 7,
        operationType: SyncOperationType.serviceLog,
        payload: {
          'service_keys': ['engine_oil_and_filter'],
          'service_date': '2026-11-27',
          'odometer_km': 45000,
          'confirm_lower': false,
        },
      );

      expect(await service.syncNow(), 0);
      expect(service.currentSnapshot.needsAttentionCount, 1);

      final flagged = await store.getQueueItem(item.clientId);
      expect(flagged?.status, SyncStatus.needsAttention);
      expect(flagged?.conflictCode, 'odometer_lower_than_latest');
      expect(flagged?.conflictLatestOdometerKm, 53000);

      // Driver confirms the reading -> sets confirm_lower: true and syncs!
      await service.confirmConflict(item.clientId);

      expect(payloads, hasLength(2));
      expect(payloads.last['confirm_lower'], isTrue);
      expect(service.currentSnapshot.needsAttentionCount, 0);
      expect(service.currentSnapshot.pendingCount, 0);
      final resolved = await store.getQueueItem(item.clientId);
      expect(resolved?.status, SyncStatus.synced);
    },
  );

  test('updateConflictOdometer updates payload and retries sync', () async {
    final seenKm = <int?>[];
    service.registerExecutor(SyncOperationType.serviceLog, (item) async {
      final km = item.payloadMap['odometer_km'] as int?;
      seenKm.add(km);
      if (km == 45000) {
        throw const ApiException(
          statusCode: 409,
          code: 'odometer_lower_than_latest',
          message: 'Lower reading',
          details: {'latest_odometer_km': 53000},
        );
      }
    });

    final item = await service.enqueue(
      vehicleId: 7,
      operationType: SyncOperationType.serviceLog,
      payload: {
        'service_keys': ['tyre_rotation'],
        'service_date': '2026-11-27',
        'odometer_km': 45000,
      },
    );

    await service.syncNow();
    expect(service.currentSnapshot.needsAttentionCount, 1);

    await service.updateConflictOdometer(item.clientId, 53500);
    expect(seenKm, [45000, 53500]);
    expect(service.currentSnapshot.needsAttentionCount, 0);
  });
}
