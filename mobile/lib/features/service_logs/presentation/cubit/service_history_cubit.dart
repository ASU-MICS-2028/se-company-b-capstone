import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/result/result.dart';
import '../../../../core/sync/sync_queue_item.dart';
import '../../../../core/sync/sync_queue_service.dart';
import '../../domain/repositories/service_logs_repository.dart';
import 'service_history_state.dart';

/// Manages Car Details → History (newest first, merged with ADR-007 offline queue).
class ServiceHistoryCubit extends Cubit<ServiceHistoryState> {
  ServiceHistoryCubit(this._repository, this._syncQueue)
    : super(const ServiceHistoryState()) {
    _syncSub = _syncQueue.stream.listen(_onSyncSnapshot);
  }

  final ServiceLogsRepository _repository;
  final SyncQueueService _syncQueue;
  StreamSubscription<SyncQueueSnapshot>? _syncSub;
  int? _vehicleId;

  Future<void> loadHistory(int vehicleId) async {
    _vehicleId = vehicleId;
    emit(
      state.copyWith(
        status: ServiceHistoryStatus.loading,
        isSyncing: _syncQueue.currentSnapshot.isSyncing,
        clearError: true,
      ),
    );
    await _reload();
  }

  Future<void> refresh() async {
    if (_vehicleId == null) return;
    await _reload();
  }

  Future<void> syncNow() async {
    await _syncQueue.syncNow(ignoreBackoff: true);
    await _reload();
  }

  Future<void> confirmConflict(String clientId) async {
    await _syncQueue.confirmConflict(clientId);
    await _reload();
  }

  Future<void> updateConflictOdometer(
    String clientId,
    int? newOdometerKm,
  ) async {
    await _syncQueue.updateConflictOdometer(clientId, newOdometerKm);
    await _reload();
  }

  Future<void> discardConflict(String clientId) async {
    await _syncQueue.discard(clientId);
    await _reload();
  }

  void _onSyncSnapshot(SyncQueueSnapshot snapshot) {
    if (isClosed) return;
    emit(state.copyWith(isSyncing: snapshot.isSyncing));
    if (!snapshot.isSyncing && _vehicleId != null) {
      unawaited(_reload());
    }
  }

  Future<void> _reload() async {
    final vehicleId = _vehicleId;
    if (vehicleId == null || isClosed) return;

    final result = await _repository.listServiceLogs(vehicleId);
    if (isClosed) return;
    switch (result) {
      case Success(:final value):
        emit(
          state.copyWith(
            status: ServiceHistoryStatus.loaded,
            logs: value,
            isSyncing: _syncQueue.currentSnapshot.isSyncing,
            clearError: true,
          ),
        );
      case Err(:final failure):
        emit(
          state.copyWith(
            status: ServiceHistoryStatus.error,
            errorMessage: failure.message,
            isSyncing: _syncQueue.currentSnapshot.isSyncing,
          ),
        );
    }
  }

  @override
  Future<void> close() async {
    await _syncSub?.cancel();
    return super.close();
  }
}
