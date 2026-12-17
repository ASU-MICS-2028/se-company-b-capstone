import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/result/result.dart';
import '../../domain/repositories/mechanics_repository.dart';
import 'my_requests_state.dart';

/// My requests: what each garage answered, and cancelling a pending one.
class MyRequestsCubit extends Cubit<MyRequestsState> {
  MyRequestsCubit(this._repository) : super(const MyRequestsState());

  final MechanicsRepository _repository;
  int _seq = 0;

  /// Opening the screen, pull to refresh, or the app coming back. A list
  /// already on screen stays there while it reloads, and if that fails.
  Future<void> load() async {
    final result = await _repository.getMyRequests();
    if (isClosed) return;
    switch (result) {
      case Success(:final value):
        emit(state.copyWith(status: MyRequestsStatus.loaded, requests: value));
      case Err(:final failure):
        if (state.status != MyRequestsStatus.loaded) {
          emit(
            MyRequestsState(
              status: MyRequestsStatus.failure,
              loadFailure: failure,
            ),
          );
        } else {
          emit(
            state.copyWith(notice: MyRequestsNotice(++_seq, failure: failure)),
          );
        }
    }
  }

  Future<void> cancel(int id) async {
    if (state.busyId != null) return;
    emit(state.copyWith(busyId: id));
    final result = await _repository.cancelRequest(id);
    if (isClosed) return;
    switch (result) {
      case Success(:final value):
        emit(
          state.copyWith(
            requests: [for (final r in state.requests) r.id == id ? value : r],
            clearBusy: true,
            notice: MyRequestsNotice(++_seq),
          ),
        );
      case Err(:final failure):
        // Usually 409 `request_closed`: the garage answered first.
        emit(
          state.copyWith(
            clearBusy: true,
            notice: MyRequestsNotice(++_seq, failure: failure),
          ),
        );
        await load();
    }
  }
}
