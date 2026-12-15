import 'package:equatable/equatable.dart';

import '../../../../core/sync/sync_status.dart';

/// An odometer reading recorded for a vehicle (US-04, US-07, ADR-007).
class OdometerReadingEntity extends Equatable {
  const OdometerReadingEntity({
    required this.vehicleId,
    required this.odometerKm,
    required this.readAt,
    this.id,
    this.clientId,
    this.source = 'manual',
    this.syncStatus = SyncStatus.synced,
  });

  final int? id;
  final String? clientId;
  final int vehicleId;
  final int odometerKm;
  final DateTime readAt;
  final String source;
  final SyncStatus syncStatus;

  @override
  List<Object?> get props => [
    id,
    clientId,
    vehicleId,
    odometerKm,
    readAt,
    source,
    syncStatus,
  ];
}
