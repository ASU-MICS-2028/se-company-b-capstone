/// Sync lifecycle state for offline-first records (ADR-007).
enum SyncStatus {
  pending('pending'),
  synced('synced'),
  needsAttention('needs_attention');

  const SyncStatus(this.wire);

  final String wire;

  static SyncStatus fromWire(String? value) {
    return SyncStatus.values.firstWhere(
      (status) => status.wire == value,
      orElse: () => SyncStatus.pending,
    );
  }
}

/// Supported offline-first write operations stored in the SQLite sync queue.
enum SyncOperationType {
  serviceLog('service_log'),
  odometerReading('odometer_reading');

  const SyncOperationType(this.wire);

  final String wire;

  static SyncOperationType fromWire(String? value) {
    return SyncOperationType.values.firstWhere(
      (type) => type.wire == value,
      orElse: () => SyncOperationType.serviceLog,
    );
  }
}
