import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:autocare_mobile/core/error/failures.dart';
import 'package:autocare_mobile/core/result/result.dart';
import '../../domain/entities/job_request.dart';
import '../../domain/repositories/job_requests_repository.dart';
import 'requests_state.dart';

/// Requests (M4), details (M4e), accept (M5), decline (M6), none (M7).
class RequestsCubit extends Cubit<RequestsState> {
  RequestsCubit(this._repository) : super(const RequestsState());

  final JobRequestsRepository _repository;
  int _seq = 0;
  bool _refreshing = false;

  /// First load: shows the loading state.
  Future<void> load() async {
    emit(const RequestsState());
    final result = await _repository.getRequests();
    if (isClosed) return;
    switch (result) {
      case Success(:final value):
        emit(
          RequestsState(
            status: RequestsStatus.loaded,
            requests: value,
            // M5: an accepted job shows the driver straight away.
            expanded: {
              for (final r in value)
                if (r.status == RequestStatus.accepted) r.id,
            },
          ),
        );
      case Err(:final failure):
        emit(
          RequestsState(status: RequestsStatus.failure, loadFailure: failure),
        );
    }
  }

  /// Pull to refresh, or the app checking for new requests: keeps the list
  /// on screen. A pending request that wasn't there before is an [arrival].
  /// [quiet] (the background check) shows no error and doesn't stack calls.
  Future<void> refresh({bool quiet = false}) async {
    if (quiet && (_refreshing || state.status == RequestsStatus.loading)) {
      return;
    }
    if (state.status != RequestsStatus.loaded) return load();
    _refreshing = true;
    final result = await _repository.getRequests();
    _refreshing = false;
    if (isClosed) return;
    switch (result) {
      case Success(:final value):
        final ids = {for (final r in value) r.id};
        final known = {for (final r in state.requests) r.id};
        final fresh = value.where((r) => r.isPending && !known.contains(r.id));
        emit(
          state.copyWith(
            requests: value,
            expanded: state.expanded.where(ids.contains).toSet(),
            // Newest first, so the first new one is the newest.
            arrival: fresh.isEmpty ? null : (request: fresh.first, seq: ++_seq),
          ),
        );
      case Err(:final failure):
        if (quiet) return;
        emit(
          state.copyWith(
            notice: _notice(RequestsNoticeKind.error, failure: failure),
          ),
        );
    }
  }

  /// A tapped push: open this request's details (M4e).
  void showDetails(int id) =>
      emit(state.copyWith(expanded: {...state.expanded, id}));

  void toggleDetails(int id) {
    final next = {...state.expanded};
    if (!next.remove(id)) next.add(id);
    emit(state.copyWith(expanded: next));
  }

  Future<void> accept(int id) => _act(
    id,
    () => _repository.accept(id),
    (updated) => state.copyWith(
      requests: [for (final r in state.requests) r.id == id ? updated : r],
      expanded: {...state.expanded, id},
      clearBusy: true,
      notice: _notice(
        RequestsNoticeKind.accepted,
        driverName: updated.driver?.name,
      ),
    ),
  );

  Future<void> decline(int id, DeclineReason? reason) => _act(
    id,
    () => _repository.decline(id, reason),
    (_) => state.copyWith(
      requests: [
        for (final r in state.requests)
          if (r.id != id) r,
      ],
      expanded: {...state.expanded}..remove(id),
      clearBusy: true,
      notice: _notice(RequestsNoticeKind.declined),
    ),
  );

  Future<void> _act(
    int id,
    Future<Result<JobRequest>> Function() call,
    RequestsState Function(JobRequest updated) onDone,
  ) async {
    if (state.busyId != null || state.status != RequestsStatus.loaded) return;
    emit(state.copyWith(busyId: id));
    final result = await call();
    if (isClosed) return;
    switch (result) {
      case Success(:final value):
        emit(onDone(value));
      case Err(:final failure)
          when failure.code == 'request_closed' ||
              failure.code == 'request_cancelled':
        emit(
          state.copyWith(
            clearBusy: true,
            notice: _notice(
              failure.code == 'request_cancelled'
                  ? RequestsNoticeKind.cancelled
                  : RequestsNoticeKind.closed,
            ),
          ),
        );
        await refresh();
      case Err(:final failure) when failure.code == 'listing_paused':
        emit(
          state.copyWith(
            clearBusy: true,
            notice: _notice(RequestsNoticeKind.paused),
          ),
        );
        await refresh();
      case Err(:final failure):
        emit(
          state.copyWith(
            clearBusy: true,
            notice: _notice(RequestsNoticeKind.error, failure: failure),
          ),
        );
    }
  }

  RequestsNotice _notice(
    RequestsNoticeKind kind, {
    String? driverName,
    Failure? failure,
  }) => RequestsNotice(kind, ++_seq, driverName: driverName, failure: failure);
}
