import 'package:equatable/equatable.dart';

import '../../domain/entities/service_log_entity.dart';

enum ServiceHistoryStatus { initial, loading, loaded, error }

class ServiceHistoryState extends Equatable {
  const ServiceHistoryState({
    this.status = ServiceHistoryStatus.initial,
    this.logs = const [],
    this.isSyncing = false,
    this.errorMessage,
  });

  final ServiceHistoryStatus status;
  final List<ServiceLogEntity> logs;
  final bool isSyncing;
  final String? errorMessage;

  int get pendingCount => logs.where((l) => l.isPending).length;
  int get needsAttentionCount => logs.where((l) => l.needsAttention).length;

  ServiceHistoryState copyWith({
    ServiceHistoryStatus? status,
    List<ServiceLogEntity>? logs,
    bool? isSyncing,
    String? errorMessage,
    bool clearError = false,
  }) {
    return ServiceHistoryState(
      status: status ?? this.status,
      logs: logs ?? this.logs,
      isSyncing: isSyncing ?? this.isSyncing,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
    );
  }

  @override
  List<Object?> get props => [status, logs, isSyncing, errorMessage];
}
