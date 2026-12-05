import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/result/result.dart';
import '../../domain/entities/search_query.dart';
import '../../domain/usecases/search_mechanics.dart';
import 'search_results_state.dart';

/// F3 · Results.
class SearchResultsCubit extends Cubit<SearchResultsState> {
  SearchResultsCubit({required SearchMechanics searchMechanics})
    : _searchMechanics = searchMechanics,
      super(const SearchResultsLoading());

  final SearchMechanics _searchMechanics;

  Future<void> search(SearchQuery query) async {
    emit(const SearchResultsLoading());
    final result = await _searchMechanics(query);
    if (isClosed) return; // the driver left the screen
    switch (result) {
      case Success(:final value):
        emit(SearchResultsLoaded(query, value));
      case Err(:final failure):
        emit(SearchResultsError(query, failure.message, code: failure.code));
    }
  }
}
