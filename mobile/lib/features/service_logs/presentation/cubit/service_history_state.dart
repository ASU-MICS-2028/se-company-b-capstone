import 'package:equatable/equatable.dart';

import '../../domain/entities/service_log_entity.dart';
import '../../../../core/error/failures.dart';

enum ServiceHistoryStatus { initial, loading, loaded, error }

class ServiceHistoryState extends Equatable {
  const ServiceHistoryState({
    this.status = ServiceHistoryStatus.initial,
    this.logs = const [],
    this.isSyncing = false,
    this.error,
  });

  final ServiceHistoryStatus status;
  final List<ServiceLogEntity> logs;
  final bool isSyncing;
  final Failure? error;

  int get pendingCount => logs.where((l) => l.isPending).length;
  int get needsAttentionCount => logs.where((l) => l.needsAttention).length;

  ServiceHistoryState copyWith({
    ServiceHistoryStatus? status,
    List<ServiceLogEntity>? logs,
    bool? isSyncing,
    Failure? error,
    bool clearError = false,
  }) {
    return ServiceHistoryState(
      status: status ?? this.status,
      logs: logs ?? this.logs,
      isSyncing: isSyncing ?? this.isSyncing,
      error: clearError ? null : (error ?? this.error),
    );
  }

  @override
  List<Object?> get props => [status, logs, isSyncing, error];
}
