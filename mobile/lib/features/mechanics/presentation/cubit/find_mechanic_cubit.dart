import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/result/result.dart';
import '../../domain/entities/search_query.dart';
import '../../domain/neighbourhood_match.dart';
import '../../domain/usecases/get_search_options.dart';
import 'find_mechanic_state.dart';

/// F1 · Find a mechanic. A Cubit because it is a simple form (ADR-006).
class FindMechanicCubit extends Cubit<FindMechanicState> {
  FindMechanicCubit({required GetSearchOptions getSearchOptions})
    : _getSearchOptions = getSearchOptions,
      super(const FindMechanicState());

  final GetSearchOptions _getSearchOptions;

  Future<void> load() async {
    if (state.optionsStatus != OptionsStatus.loading) {
      emit(state.copyWith(optionsStatus: OptionsStatus.loading)); // retry
    }
    final result = await _getSearchOptions();
    switch (result) {
      case Success(:final value):
        emit(
          state.copyWith(
            optionsStatus: OptionsStatus.ready,
            services: value.services,
            neighbourhoods: value.neighbourhoods,
          ),
        );
      case Err(:final failure):
        emit(
          state.copyWith(
            optionsStatus: OptionsStatus.error,
            errorMessage: failure.message,
          ),
        );
    }
  }

  void selectService(String serviceId) =>
      emit(state.copyWith(serviceId: serviceId));

  /// Typing (or tapping a suggestion) clears the F6 message.
  void setNeighbourhood(String neighbourhood) => emit(
    state.copyWith(
      neighbourhood: neighbourhood,
      unknownNeighbourhood: () => null,
      neighbourhoodSuggestions: const [],
    ),
  );

  void selectRadius(int radiusKm) => emit(state.copyWith(radiusKm: radiusKm));

  /// Returns the query to search, or null and shows F6 when we don't cover
  /// the neighbourhood. The name is sent in its supported spelling.
  SearchQuery? submit() {
    final query = state.query;
    if (query == null) return null;
    if (state.neighbourhoods.isEmpty) return query; // let the server decide
    final known = matchNeighbourhood(query.neighbourhood, state.neighbourhoods);
    if (known == null) {
      emit(
        state.copyWith(
          unknownNeighbourhood: () => query.neighbourhood,
          neighbourhoodSuggestions: suggestNeighbourhoods(
            query.neighbourhood,
            state.neighbourhoods,
          ),
        ),
      );
      return null;
    }
    return query.copyWith(neighbourhood: known);
  }
}
