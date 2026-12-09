import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/error/failures.dart';
import '../../../../core/result/result.dart';
import '../../domain/entities/search_query.dart';
import '../../domain/usecases/search_mechanics.dart';
import 'search_results_state.dart';

/// F3 · Results, with the empty states F4 and F5 (US-10).
class SearchResultsCubit extends Cubit<SearchResultsState> {
  SearchResultsCubit({
    required SearchMechanics searchMechanics,
    required SearchQuery query,
  }) : _searchMechanics = searchMechanics,
       super(SearchResultsLoading(query));

  final SearchMechanics _searchMechanics;

  Future<void> search(SearchQuery query) async {
    emit(SearchResultsLoading(query));
    final result = await _searchMechanics(query);
    if (isClosed) return; // the driver left the screen
    switch (result) {
      case Success(:final value):
        emit(SearchResultsLoaded(query, value));
      case Err(:final failure):
        emit(
          SearchResultsError(
            query,
            failure.message,
            code: failure.code,
            suggestions: _suggestions(failure),
          ),
        );
    }
  }

  /// Runs the current search again (Retry).
  Future<void> retry() => search(state.query);

  /// F4: "Search within 20 km".
  Future<void> widenTo(int radiusKm) =>
      search(state.query.copyWith(radiusKm: radiusKm));

  /// "Include unavailable" when everyone nearby reported unavailable.
  Future<void> includeUnavailable() =>
      search(state.query.copyWith(includeUnavailable: true));

  /// F6 fallback: try a suggested neighbourhood.
  Future<void> useNeighbourhood(String name) =>
      search(state.query.copyWith(neighbourhood: name));

  static List<String> _suggestions(Failure failure) {
    if (failure is! ValidationFailure) return const [];
    final details = failure.details;
    if (details is! Map || details['suggestions'] is! List) return const [];
    return (details['suggestions'] as List).whereType<String>().toList();
  }
}
