import 'dart:async';
import 'dart:convert';

import '../error/exceptions.dart';
import '../network/network_info.dart';
import 'local_sync_database.dart';
import 'sync_queue_item.dart';
import 'sync_status.dart';

/// Feature-supplied executor that sends a single queued item to the API.
///
/// Throws [NetworkException] on connectivity loss/timeout (item stays `pending`
/// with backoff) or [ApiException] on 4xx/5xx responses (409 and validation
/// rejections become `needsAttention`).
typedef SyncOperationExecutor = Future<void> Function(SyncQueueItem item);

/// Coordinates the ADR-007 offline-first SQLite sync queue.
///
/// - Persists records as `pending` in SQLite before attempting upload.
/// - Drains pending records when connectivity returns, on app open / resume,
///   or when the driver taps "Sync now".
/// - Retries network failures with exponential backoff (5 s, 30 s, 2 min).
/// - Surfaces server 409 conflicts (lower mileage / unusual jump) as
///   `needsAttention` so the driver gets the confirm-or-change choice.
class SyncQueueService {
  SyncQueueService({
    required LocalSyncStore store,
    required NetworkInfo networkInfo,
    DateTime Function()? clock,
    bool startConnectivityListener = true,
  }) : _store = store,
       _networkInfo = networkInfo,
       _clock = clock ?? DateTime.now {
    if (startConnectivityListener) {
      _connectivitySub = _networkInfo.onStatusChanged.listen((connected) {
        if (connected) {
          unawaited(syncNow(ignoreBackoff: true));
        }
      });
    }
  }

  static const List<Duration> retryBackoff = [
    Duration(seconds: 5),
    Duration(seconds: 30),
    Duration(minutes: 2),
  ];

  final LocalSyncStore _store;
  final NetworkInfo _networkInfo;
  final DateTime Function() _clock;
  final Map<SyncOperationType, SyncOperationExecutor> _executors = {};
  final StreamController<SyncQueueSnapshot> _controller =
      StreamController<SyncQueueSnapshot>.broadcast();

  StreamSubscription<bool>? _connectivitySub;
  SyncQueueSnapshot _snapshot = const SyncQueueSnapshot();
  final Set<String> _inFlightClientIds = <String>{};
  bool _isSyncing = false;
  int _sequence = 0;

  SyncQueueSnapshot get currentSnapshot => _snapshot;
  Stream<SyncQueueSnapshot> get stream => _controller.stream;

  bool isInFlight(String clientId) => _inFlightClientIds.contains(clientId);

  void endInFlight(String clientId) {
    _inFlightClientIds.remove(clientId);
  }

  void registerExecutor(
    SyncOperationType type,
    SyncOperationExecutor executor,
  ) {
    _executors[type] = executor;
  }

  /// Generates a deterministic-format unique client ID for idempotent retries.
  String generateClientId(String prefix) {
    _sequence++;
    final ts = _clock().toUtc().microsecondsSinceEpoch;
    return '${prefix}_${ts}_$_sequence';
  }

  /// Loads persisted queue items into the published snapshot.
  Future<SyncQueueSnapshot> refresh() async {
    final items = await _store.listQueueItems(
      statuses: const [SyncStatus.pending, SyncStatus.needsAttention],
    );
    _emit(_snapshot.copyWith(items: items, isSyncing: _isSyncing));
    return _snapshot;
  }

  /// Persists a new queued write as `pending` in SQLite immediately.
  ///
  /// Pass [markInFlight] = `true` when the caller will immediately attempt an
  /// online POST for this item so concurrent [syncNow] passes skip it until
  /// [endInFlight] is called.
  Future<SyncQueueItem> enqueue({
    required int vehicleId,
    required SyncOperationType operationType,
    required Map<String, dynamic> payload,
    String? clientId,
    bool markInFlight = false,
  }) async {
    final now = _clock().toUtc();
    final id = clientId ?? generateClientId(operationType.wire);
    if (markInFlight) {
      _inFlightClientIds.add(id);
    }
    final item = SyncQueueItem(
      clientId: id,
      vehicleId: vehicleId,
      operationType: operationType,
      payloadJson: jsonEncode(payload),
      status: SyncStatus.pending,
      createdAt: now,
      updatedAt: now,
    );
    await _store.upsertQueueItem(item);
    await refresh();
    return item;
  }

  /// Marks a queued record as `synced` and refreshes the live snapshot.
  Future<void> markSynced(String clientId) async {
    final existing = await _store.getQueueItem(clientId);
    if (existing == null) return;
    await _store.upsertQueueItem(
      existing.copyWith(
        status: SyncStatus.synced,
        updatedAt: _clock().toUtc(),
        clearNextAttemptAt: true,
        clearConflict: true,
      ),
    );
    _snapshot = _snapshot.copyWith(lastSyncedAt: _clock().toUtc());
    await refresh();
  }

  /// Removes a queued item (used when the online form handles a 409 inline or
  /// the driver discards a rejected item).
  Future<void> discard(String clientId) async {
    await _store.deleteQueueItem(clientId);
    await refresh();
  }

  /// Drains all due `pending` items in FIFO order.
  ///
  /// Returns the number of items synced during this pass.
  Future<int> syncNow({bool ignoreBackoff = false}) async {
    if (_isSyncing) return 0;
    _isSyncing = true;
    await refresh();

    var syncedCount = 0;
    try {
      final connected = await _networkInfo.isConnected;
      if (!connected) {
        return 0;
      }

      final pending = await _store.listQueueItems(
        statuses: const [SyncStatus.pending],
      );
      final now = _clock().toUtc();

      for (final item in pending) {
        if (_inFlightClientIds.contains(item.clientId)) {
          continue;
        }
        if (!ignoreBackoff &&
            item.nextAttemptAt != null &&
            item.nextAttemptAt!.isAfter(now)) {
          continue;
        }
        final executor = _executors[item.operationType];
        if (executor == null) continue;

        _inFlightClientIds.add(item.clientId);
        try {
          await executor(item);
          await _store.upsertQueueItem(
            item.copyWith(
              status: SyncStatus.synced,
              updatedAt: _clock().toUtc(),
              clearNextAttemptAt: true,
              clearConflict: true,
            ),
          );
          syncedCount++;
          _snapshot = _snapshot.copyWith(lastSyncedAt: _clock().toUtc());
        } on NetworkException {
          final nextRetry = item.retryCount + 1;
          final delayIndex = (nextRetry - 1).clamp(0, retryBackoff.length - 1);
          await _store.upsertQueueItem(
            item.copyWith(
              status: SyncStatus.pending,
              retryCount: nextRetry,
              updatedAt: _clock().toUtc(),
              nextAttemptAt: _clock().toUtc().add(retryBackoff[delayIndex]),
            ),
          );
        } on ApiException catch (e) {
          if (e.statusCode == 409 ||
              e.statusCode == 400 ||
              e.statusCode == 422) {
            await _store.upsertQueueItem(
              item.copyWith(
                status: SyncStatus.needsAttention,
                updatedAt: _clock().toUtc(),
                clearNextAttemptAt: true,
                conflictCode: e.code,
                conflictMessage: e.message,
                conflictDetailsJson: e.details != null
                    ? jsonEncode(e.details)
                    : null,
              ),
            );
          } else {
            // Transient 5xx — treat like retryable backoff.
            final nextRetry = item.retryCount + 1;
            final delayIndex = (nextRetry - 1).clamp(
              0,
              retryBackoff.length - 1,
            );
            await _store.upsertQueueItem(
              item.copyWith(
                status: SyncStatus.pending,
                retryCount: nextRetry,
                updatedAt: _clock().toUtc(),
                nextAttemptAt: _clock().toUtc().add(retryBackoff[delayIndex]),
              ),
            );
          }
        } finally {
          _inFlightClientIds.remove(item.clientId);
        }
      }
    } finally {
      _isSyncing = false;
      await refresh();
    }

    return syncedCount;
  }

  /// Resolves a `needsAttention` 409 item by confirming the flagged reading
  /// (`confirm_lower` or `confirm_jump`) and immediately re-attempting sync.
  Future<void> confirmConflict(String clientId) async {
    final item = await _store.getQueueItem(clientId);
    if (item == null) return;

    final payload = Map<String, dynamic>.from(item.payloadMap);
    if (item.conflictCode == 'odometer_jump_unusual') {
      payload['confirm_jump'] = true;
    } else {
      payload['confirm_lower'] = true;
    }

    await _store.upsertQueueItem(
      item.copyWith(
        payloadJson: jsonEncode(payload),
        status: SyncStatus.pending,
        retryCount: 0,
        updatedAt: _clock().toUtc(),
        clearNextAttemptAt: true,
        clearConflict: true,
      ),
    );
    await refresh();
    await syncNow(ignoreBackoff: true);
  }

  /// Resolves a `needsAttention` item by updating its odometer reading and
  /// retrying sync immediately.
  Future<void> updateConflictOdometer(
    String clientId,
    int? newOdometerKm,
  ) async {
    final item = await _store.getQueueItem(clientId);
    if (item == null) return;

    final payload = Map<String, dynamic>.from(item.payloadMap);
    if (newOdometerKm == null) {
      payload.remove('odometer_km');
    } else {
      payload['odometer_km'] = newOdometerKm;
    }
    payload['confirm_lower'] = false;
    payload['confirm_jump'] = false;

    await _store.upsertQueueItem(
      item.copyWith(
        payloadJson: jsonEncode(payload),
        status: SyncStatus.pending,
        retryCount: 0,
        updatedAt: _clock().toUtc(),
        clearNextAttemptAt: true,
        clearConflict: true,
      ),
    );
    await refresh();
    await syncNow(ignoreBackoff: true);
  }

  /// Clears all locally persisted sync state (called on sign-out).
  Future<void> clearAll() async {
    await _store.clearAll();
    _emit(const SyncQueueSnapshot());
  }

  void _emit(SyncQueueSnapshot next) {
    _snapshot = next;
    if (!_controller.isClosed) {
      _controller.add(next);
    }
  }

  Future<void> dispose() async {
    await _connectivitySub?.cancel();
    await _controller.close();
  }
}
