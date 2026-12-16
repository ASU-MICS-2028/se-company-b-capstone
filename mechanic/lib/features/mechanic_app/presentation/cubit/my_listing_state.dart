import 'package:equatable/equatable.dart';

import 'package:autocare_mobile/core/error/failures.dart';
import '../../domain/entities/my_listing.dart';

enum MyListingStatus { loading, loaded, failure }

class MyListingState extends Equatable {
  const MyListingState({
    this.status = MyListingStatus.loading,
    this.listing,
    this.selected,
    this.saving = false,
    this.justSaved = false,
    this.loadFailure,
    this.saveFailure,
  });

  final MyListingStatus status;
  final MyListing? listing;

  /// The option ticked on M1, which may differ from what was last reported.
  final ReportableAvailability? selected;
  final bool saving;

  /// M2: the report was saved in this visit, so "Last updated just now".
  final bool justSaved;
  final Failure? loadFailure;
  final Failure? saveFailure;

  bool get canSave =>
      listing != null && !listing!.paused && selected != null && !saving;

  MyListingState copyWith({
    MyListingStatus? status,
    MyListing? listing,
    ReportableAvailability? selected,
    bool? saving,
    bool? justSaved,
    Failure? loadFailure,
    Failure? saveFailure,
    bool clearSaveFailure = false,
  }) => MyListingState(
    status: status ?? this.status,
    listing: listing ?? this.listing,
    selected: selected ?? this.selected,
    saving: saving ?? this.saving,
    justSaved: justSaved ?? this.justSaved,
    loadFailure: loadFailure ?? this.loadFailure,
    saveFailure: clearSaveFailure ? null : (saveFailure ?? this.saveFailure),
  );

  @override
  List<Object?> get props => [
    status,
    listing,
    selected,
    saving,
    justSaved,
    loadFailure,
    saveFailure,
  ];
}
