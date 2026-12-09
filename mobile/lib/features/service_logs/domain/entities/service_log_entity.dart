import 'package:equatable/equatable.dart';

import '../../../../core/sync/sync_status.dart';
import 'service_key.dart';

/// A logged maintenance entry shown in Car Details → History (US-04, ADR-007).
class ServiceLogEntity extends Equatable {
  const ServiceLogEntity({
    required this.vehicleId,
    required this.serviceKey,
    required this.serviceDate,
    required this.createdAt,
    this.id,
    this.clientId,
    this.odometerKm,
    this.confirmed = false,
    this.oilMeetsSpec,
    this.minderResetOn,
    this.notes,
    this.syncStatus = SyncStatus.synced,
    this.conflictCode,
    this.conflictMessage,
    this.conflictLatestOdometerKm,
  });

  final int? id;
  final String? clientId;
  final int vehicleId;
  final ServiceKey serviceKey;
  final DateTime serviceDate;
  final int? odometerKm;
  final bool confirmed;
  final bool? oilMeetsSpec;
  final DateTime? minderResetOn;
  final String? notes;
  final DateTime createdAt;
  final SyncStatus syncStatus;
  final String? conflictCode;
  final String? conflictMessage;
  final int? conflictLatestOdometerKm;

  bool get isPending => syncStatus == SyncStatus.pending;
  bool get needsAttention => syncStatus == SyncStatus.needsAttention;
  bool get isSynced => syncStatus == SyncStatus.synced;

  @override
  List<Object?> get props => [
    id,
    clientId,
    vehicleId,
    serviceKey,
    serviceDate,
    odometerKm,
    confirmed,
    oilMeetsSpec,
    minderResetOn,
    notes,
    createdAt,
    syncStatus,
    conflictCode,
    conflictMessage,
    conflictLatestOdometerKm,
  ];
}
