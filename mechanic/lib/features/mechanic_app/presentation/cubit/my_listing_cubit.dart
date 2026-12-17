import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:autocare_mobile/core/result/result.dart';
import '../../domain/entities/my_listing.dart';
import '../../domain/repositories/my_listing_repository.dart';
import 'my_listing_state.dart';

/// My listing (M1), availability saved (M2) and listing paused (M3).
class MyListingCubit extends Cubit<MyListingState> {
  MyListingCubit(this._repository) : super(const MyListingState());

  final MyListingRepository _repository;

  Future<void> load() async {
    emit(const MyListingState());
    final result = await _repository.getListing();
    if (isClosed) return;
    switch (result) {
      case Success(:final value):
        emit(
          MyListingState(
            status: MyListingStatus.loaded,
            listing: value,
            selected: value.reportedStatus,
          ),
        );
      case Err(:final failure):
        emit(
          MyListingState(status: MyListingStatus.failure, loadFailure: failure),
        );
    }
  }

  void select(ReportableAvailability status) {
    final listing = state.listing;
    if (listing == null || listing.paused || state.saving) return;
    emit(
      state.copyWith(
        selected: status,
        justSaved: false,
        clearSaveFailure: true,
      ),
    );
  }

  /// Saving the same status again is allowed: it restarts the 24-hour clock
  /// after which drivers see "Availability unknown".
  Future<void> save() async {
    final listing = state.listing;
    final status = state.selected;
    if (!state.canSave || listing == null || status == null) return;
    emit(
      state.copyWith(saving: true, justSaved: false, clearSaveFailure: true),
    );

    final result = await _repository.reportAvailability(listing.id, status);
    if (isClosed) return;
    switch (result) {
      case Success(:final value):
        emit(
          state.copyWith(
            listing: listing.withAvailability(status, value),
            saving: false,
            justSaved: true,
          ),
        );
      case Err(:final failure) when failure.code == 'listing_paused':
        // Suspended since the page loaded: reload to show M3 and its reason.
        await load();
      case Err(:final failure):
        emit(state.copyWith(saving: false, saveFailure: failure));
    }
  }
}
