import 'package:equatable/equatable.dart';

import 'package:autocare_mobile/core/error/failures.dart';
import '../../domain/entities/job_request.dart';

enum RequestsStatus { loading, loaded, failure }

enum RequestsNoticeKind {
  /// M5: "Accepted. Call Ama to confirm."
  accepted,
  declined,

  /// 409 `request_closed`: handled elsewhere (another device, or Nkenten).
  closed,

  /// 409 `request_cancelled`: the driver withdrew it.
  cancelled,

  /// 409 `listing_paused`: the listing was suspended (M3).
  paused,
  error,
}

/// A one-off message for the page to show as a snackbar. [seq] makes every
/// notice different, so the same message twice is shown twice.
class RequestsNotice extends Equatable {
  const RequestsNotice(this.kind, this.seq, {this.driverName, this.failure});

  final RequestsNoticeKind kind;
  final int seq;
  final String? driverName;
  final Failure? failure;

  @override
  List<Object?> get props => [kind, seq, driverName, failure];
}

class RequestsState extends Equatable {
  const RequestsState({
    this.status = RequestsStatus.loading,
    this.requests = const [],
    this.expanded = const {},
    this.busyId,
    this.loadFailure,
    this.notice,
    this.arrival,
  });

  final RequestsStatus status;

  /// Newest first, as the API sends them.
  final List<JobRequest> requests;

  /// Cards with Details open (M4e).
  final Set<int> expanded;

  /// The request being accepted or declined right now.
  final int? busyId;
  final Failure? loadFailure;
  final RequestsNotice? notice;

  /// A pending request that came in on a refresh (not on the first load):
  /// the app tells the mechanic on any tab. [seq] as on [RequestsNotice].
  final ({JobRequest request, int seq})? arrival;

  List<JobRequest> get pending => [
    for (final r in requests)
      if (r.status == RequestStatus.pending) r,
  ];

  List<JobRequest> get accepted => [
    for (final r in requests)
      if (r.status == RequestStatus.accepted) r,
  ];

  /// M7: nothing new and nothing accepted.
  bool get isEmpty => status == RequestsStatus.loaded && requests.isEmpty;

  RequestsState copyWith({
    RequestsStatus? status,
    List<JobRequest>? requests,
    Set<int>? expanded,
    int? busyId,
    bool clearBusy = false,
    Failure? loadFailure,
    RequestsNotice? notice,
    ({JobRequest request, int seq})? arrival,
  }) => RequestsState(
    status: status ?? this.status,
    requests: requests ?? this.requests,
    expanded: expanded ?? this.expanded,
    busyId: clearBusy ? null : (busyId ?? this.busyId),
    loadFailure: loadFailure ?? this.loadFailure,
    notice: notice ?? this.notice,
    arrival: arrival ?? this.arrival,
  );

  @override
  List<Object?> get props => [
    status,
    requests,
    expanded,
    busyId,
    loadFailure,
    notice,
    arrival,
  ];
}
