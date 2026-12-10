import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/result/result.dart';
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

  void setNeighbourhood(String neighbourhood) =>
      emit(state.copyWith(neighbourhood: neighbourhood));

  void selectRadius(int radiusKm) => emit(state.copyWith(radiusKm: radiusKm));
}
