import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';

import 'sync_queue_item.dart';
import 'sync_queue_service.dart';

/// App-level Cubit publishing [SyncQueueSnapshot] for pending/conflict banners.
class SyncCubit extends Cubit<SyncQueueSnapshot> {
  SyncCubit(this._service) : super(_service.currentSnapshot) {
    _sub = _service.stream.listen(emit);
  }

  final SyncQueueService _service;
  StreamSubscription<SyncQueueSnapshot>? _sub;

  Future<void> initialize() async {
    await _service.refresh();
    await _service.syncNow(ignoreBackoff: true);
  }

  Future<void> onAppResumed() => _service.syncNow(ignoreBackoff: false);

  Future<int> syncNow() => _service.syncNow(ignoreBackoff: true);

  Future<void> confirmConflict(String clientId) =>
      _service.confirmConflict(clientId);

  Future<void> updateConflictOdometer(String clientId, int? odometerKm) =>
      _service.updateConflictOdometer(clientId, odometerKm);

  Future<void> discardConflict(String clientId) => _service.discard(clientId);

  @override
  Future<void> close() async {
    await _sub?.cancel();
    return super.close();
  }
}
