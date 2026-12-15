import 'dart:convert';

import 'package:equatable/equatable.dart';

import 'sync_status.dart';

/// A locally persisted write awaiting or recovering from sync with the API (ADR-007).
class SyncQueueItem extends Equatable {
  const SyncQueueItem({
    required this.clientId,
    required this.vehicleId,
    required this.operationType,
    required this.payloadJson,
    required this.status,
    required this.createdAt,
    required this.updatedAt,
    this.retryCount = 0,
    this.nextAttemptAt,
    this.conflictCode,
    this.conflictMessage,
    this.conflictDetailsJson,
  });

  final String clientId;
  final int vehicleId;
  final SyncOperationType operationType;
  final String payloadJson;
  final SyncStatus status;
  final DateTime createdAt;
  final DateTime updatedAt;
  final int retryCount;
  final DateTime? nextAttemptAt;
  final String? conflictCode;
  final String? conflictMessage;
  final String? conflictDetailsJson;

  Map<String, dynamic> get payloadMap {
    final decoded = jsonDecode(payloadJson);
    if (decoded is Map<String, dynamic>) {
      return decoded;
    }
    return const <String, dynamic>{};
  }

  Map<String, dynamic>? get conflictDetailsMap {
    if (conflictDetailsJson == null || conflictDetailsJson!.isEmpty) {
      return null;
    }
    try {
      final decoded = jsonDecode(conflictDetailsJson!);
      return decoded is Map<String, dynamic> ? decoded : null;
    } on FormatException {
      return null;
    }
  }

  int? get conflictLatestOdometerKm {
    final raw = conflictDetailsMap?['latest_odometer_km'];
    if (raw is int) return raw;
    if (raw is num) return raw.round();
    if (raw is String) return double.tryParse(raw)?.round();
    return null;
  }

  SyncQueueItem copyWith({
    String? payloadJson,
    SyncStatus? status,
    DateTime? updatedAt,
    int? retryCount,
    DateTime? nextAttemptAt,
    bool clearNextAttemptAt = false,
    String? conflictCode,
    String? conflictMessage,
    String? conflictDetailsJson,
    bool clearConflict = false,
  }) {
    return SyncQueueItem(
      clientId: clientId,
      vehicleId: vehicleId,
      operationType: operationType,
      payloadJson: payloadJson ?? this.payloadJson,
      status: status ?? this.status,
      createdAt: createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      retryCount: retryCount ?? this.retryCount,
      nextAttemptAt: clearNextAttemptAt
          ? null
          : (nextAttemptAt ?? this.nextAttemptAt),
      conflictCode: clearConflict ? null : (conflictCode ?? this.conflictCode),
      conflictMessage: clearConflict
          ? null
          : (conflictMessage ?? this.conflictMessage),
      conflictDetailsJson: clearConflict
          ? null
          : (conflictDetailsJson ?? this.conflictDetailsJson),
    );
  }

  Map<String, Object?> toDbMap() {
    return <String, Object?>{
      'client_id': clientId,
      'vehicle_id': vehicleId,
      'operation_type': operationType.wire,
      'payload_json': payloadJson,
      'status': status.wire,
      'created_at': createdAt.toUtc().toIso8601String(),
      'updated_at': updatedAt.toUtc().toIso8601String(),
      'retry_count': retryCount,
      'next_attempt_at': nextAttemptAt?.toUtc().toIso8601String(),
      'conflict_code': conflictCode,
      'conflict_message': conflictMessage,
      'conflict_details_json': conflictDetailsJson,
    };
  }

  factory SyncQueueItem.fromDbMap(Map<String, Object?> map) {
    return SyncQueueItem(
      clientId: map['client_id'] as String,
      vehicleId: map['vehicle_id'] as int,
      operationType: SyncOperationType.fromWire(
        map['operation_type'] as String?,
      ),
      payloadJson: map['payload_json'] as String,
      status: SyncStatus.fromWire(map['status'] as String?),
      createdAt: DateTime.parse(map['created_at'] as String),
      updatedAt: DateTime.parse(map['updated_at'] as String),
      retryCount: (map['retry_count'] as int?) ?? 0,
      nextAttemptAt: map['next_attempt_at'] != null
          ? DateTime.parse(map['next_attempt_at'] as String)
          : null,
      conflictCode: map['conflict_code'] as String?,
      conflictMessage: map['conflict_message'] as String?,
      conflictDetailsJson: map['conflict_details_json'] as String?,
    );
  }

  @override
  List<Object?> get props => [
    clientId,
    vehicleId,
    operationType,
    payloadJson,
    status,
    createdAt,
    updatedAt,
    retryCount,
    nextAttemptAt,
    conflictCode,
    conflictMessage,
    conflictDetailsJson,
  ];
}

/// Cached server-side service log row stored in SQLite for offline history viewing.
class CachedServiceLogRecord extends Equatable {
  const CachedServiceLogRecord({
    required this.serverId,
    required this.vehicleId,
    required this.serviceKey,
    required this.serviceDate,
    required this.odometerKm,
    required this.confirmed,
    required this.oilMeetsSpec,
    required this.minderResetOn,
    required this.notes,
    required this.createdAt,
  });

  final int serverId;
  final int vehicleId;
  final String serviceKey;
  final String serviceDate;
  final int? odometerKm;
  final bool confirmed;
  final bool? oilMeetsSpec;
  final String? minderResetOn;
  final String? notes;
  final DateTime createdAt;

  Map<String, Object?> toDbMap() {
    return <String, Object?>{
      'server_id': serverId,
      'vehicle_id': vehicleId,
      'service_key': serviceKey,
      'service_date': serviceDate,
      'odometer_km': odometerKm,
      'confirmed': confirmed ? 1 : 0,
      'oil_meets_spec': oilMeetsSpec == null ? null : (oilMeetsSpec! ? 1 : 0),
      'minder_reset_on': minderResetOn,
      'notes': notes,
      'created_at': createdAt.toUtc().toIso8601String(),
    };
  }

  factory CachedServiceLogRecord.fromDbMap(Map<String, Object?> map) {
    final oilRaw = map['oil_meets_spec'] as int?;
    return CachedServiceLogRecord(
      serverId: map['server_id'] as int,
      vehicleId: map['vehicle_id'] as int,
      serviceKey: map['service_key'] as String,
      serviceDate: map['service_date'] as String,
      odometerKm: map['odometer_km'] as int?,
      confirmed: ((map['confirmed'] as int?) ?? 0) == 1,
      oilMeetsSpec: oilRaw == null ? null : oilRaw == 1,
      minderResetOn: map['minder_reset_on'] as String?,
      notes: map['notes'] as String?,
      createdAt: DateTime.parse(map['created_at'] as String),
    );
  }

  @override
  List<Object?> get props => [
    serverId,
    vehicleId,
    serviceKey,
    serviceDate,
    odometerKm,
    confirmed,
    oilMeetsSpec,
    minderResetOn,
    notes,
    createdAt,
  ];
}

/// Live snapshot of the offline sync queue published to the UI.
class SyncQueueSnapshot extends Equatable {
  const SyncQueueSnapshot({
    this.items = const [],
    this.isSyncing = false,
    this.lastSyncedAt,
  });

  final List<SyncQueueItem> items;
  final bool isSyncing;
  final DateTime? lastSyncedAt;

  List<SyncQueueItem> get pendingItems =>
      items.where((i) => i.status == SyncStatus.pending).toList();

  List<SyncQueueItem> get needsAttentionItems =>
      items.where((i) => i.status == SyncStatus.needsAttention).toList();

  int get pendingCount => pendingItems.length;
  int get needsAttentionCount => needsAttentionItems.length;
  bool get hasUnsyncedWork => pendingCount > 0 || needsAttentionCount > 0;

  List<SyncQueueItem> itemsForVehicle(int vehicleId) =>
      items.where((i) => i.vehicleId == vehicleId).toList();

  SyncQueueSnapshot copyWith({
    List<SyncQueueItem>? items,
    bool? isSyncing,
    DateTime? lastSyncedAt,
  }) {
    return SyncQueueSnapshot(
      items: items ?? this.items,
      isSyncing: isSyncing ?? this.isSyncing,
      lastSyncedAt: lastSyncedAt ?? this.lastSyncedAt,
    );
  }

  @override
  List<Object?> get props => [items, isSyncing, lastSyncedAt];
}
