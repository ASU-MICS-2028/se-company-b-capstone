import 'package:equatable/equatable.dart';

import '../../../../core/error/failures.dart';
import '../../domain/entities/my_request.dart';

enum MyRequestsStatus { loading, loaded, failure }

/// A one-off snackbar. [seq] makes the same message twice show twice.
class MyRequestsNotice extends Equatable {
  const MyRequestsNotice(this.seq, {this.failure});

  /// Null: "Request cancelled". Otherwise the cancel failed.
  final Failure? failure;
  final int seq;

  @override
  List<Object?> get props => [seq, failure];
}

class MyRequestsState extends Equatable {
  const MyRequestsState({
    this.status = MyRequestsStatus.loading,
    this.requests = const [],
    this.busyId,
    this.loadFailure,
    this.notice,
  });

  final MyRequestsStatus status;

  /// Newest first, as the API sends them.
  final List<MyRequest> requests;

  /// The request being cancelled right now.
  final int? busyId;
  final Failure? loadFailure;
  final MyRequestsNotice? notice;

  MyRequestsState copyWith({
    MyRequestsStatus? status,
    List<MyRequest>? requests,
    int? busyId,
    bool clearBusy = false,
    MyRequestsNotice? notice,
  }) => MyRequestsState(
    status: status ?? this.status,
    requests: requests ?? this.requests,
    busyId: clearBusy ? null : (busyId ?? this.busyId),
    loadFailure: loadFailure,
    notice: notice ?? this.notice,
  );

  @override
  List<Object?> get props => [status, requests, busyId, loadFailure, notice];
}
