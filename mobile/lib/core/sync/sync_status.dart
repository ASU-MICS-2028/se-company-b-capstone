/// Sync state for offline-first local records (ADR-007).
enum SyncStatus {
  /// Saved locally on the phone; waiting to upload to the API.
  pending,

  /// Confirmed stored on the server.
  synced,

  /// Rejected by the server (e.g. 409 lower mileage) and needs user confirmation.
  needsAttention,
}
