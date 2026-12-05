import 'package:autocare_mobile/core/error/failures.dart';
import 'package:autocare_mobile/core/result/result.dart';
import 'package:autocare_mobile/features/mechanics/domain/entities/search_query.dart';
import 'package:autocare_mobile/features/mechanics/domain/entities/search_results.dart';
import 'package:autocare_mobile/features/mechanics/domain/usecases/get_search_options.dart';
import 'package:autocare_mobile/features/mechanics/domain/usecases/search_mechanics.dart';
import 'package:autocare_mobile/features/mechanics/presentation/cubit/find_mechanic_cubit.dart';
import 'package:autocare_mobile/features/mechanics/presentation/cubit/find_mechanic_state.dart';
import 'package:autocare_mobile/features/mechanics/presentation/cubit/search_results_cubit.dart';
import 'package:autocare_mobile/features/mechanics/presentation/cubit/search_results_state.dart';
import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import '../fixtures.dart';

class _MockGetSearchOptions extends Mock implements GetSearchOptions {}

class _MockSearchMechanics extends Mock implements SearchMechanics {}

void main() {
  const options = SearchOptions(
    services: [brakes, evHighVoltage],
    neighbourhoods: ['Osu', 'Labone'],
  );
  const query = SearchQuery(serviceId: 'brake_service', neighbourhood: 'Osu');

  setUpAll(() => registerFallbackValue(query));

  group('FindMechanicCubit', () {
    late _MockGetSearchOptions getSearchOptions;

    setUp(() => getSearchOptions = _MockGetSearchOptions());

    blocTest<FindMechanicCubit, FindMechanicState>(
      'loads services and neighbourhoods',
      build: () {
        when(
          () => getSearchOptions(),
        ).thenAnswer((_) async => const Success(options));
        return FindMechanicCubit(getSearchOptions: getSearchOptions);
      },
      act: (cubit) => cubit.load(),
      expect: () => const [
        FindMechanicState(
          optionsStatus: OptionsStatus.ready,
          services: [brakes, evHighVoltage],
          neighbourhoods: ['Osu', 'Labone'],
        ),
      ],
    );

    blocTest<FindMechanicCubit, FindMechanicState>(
      'shows the error when the lists cannot load',
      build: () {
        when(
          () => getSearchOptions(),
        ).thenAnswer((_) async => const Err(NetworkFailure('offline')));
        return FindMechanicCubit(getSearchOptions: getSearchOptions);
      },
      act: (cubit) => cubit.load(),
      expect: () => const [
        FindMechanicState(
          optionsStatus: OptionsStatus.error,
          errorMessage: 'offline',
        ),
      ],
    );

    blocTest<FindMechanicCubit, FindMechanicState>(
      'builds a query only once a searchable service and a neighbourhood are set',
      build: () => FindMechanicCubit(getSearchOptions: getSearchOptions),
      seed: () => const FindMechanicState(
        optionsStatus: OptionsStatus.ready,
        services: [brakes, evHighVoltage],
      ),
      act: (cubit) {
        cubit
          ..selectService('ev_high_voltage')
          ..setNeighbourhood('  Osu ')
          ..selectRadius(20);
        expect(cubit.state.query, isNull); // EV high-voltage is not searchable
        cubit.selectService('brake_service');
      },
      verify: (cubit) => expect(
        cubit.state.query,
        const SearchQuery(
          serviceId: 'brake_service',
          neighbourhood: 'Osu',
          radiusKm: 20,
        ),
      ),
    );
  });

  group('SearchResultsCubit', () {
    late _MockSearchMechanics searchMechanics;
    final results = SearchResults(
      radiusKm: 10,
      assessed: [match()],
      notAssessed: const [],
    );

    setUp(() => searchMechanics = _MockSearchMechanics());

    blocTest<SearchResultsCubit, SearchResultsState>(
      'emits the results for the query',
      build: () {
        when(
          () => searchMechanics(any()),
        ).thenAnswer((_) async => Success(results));
        return SearchResultsCubit(searchMechanics: searchMechanics);
      },
      act: (cubit) => cubit.search(query),
      expect: () => [
        const SearchResultsLoading(),
        SearchResultsLoaded(query, results),
      ],
    );

    blocTest<SearchResultsCubit, SearchResultsState>(
      'keeps the failure code so screens can react to it',
      build: () {
        when(() => searchMechanics(any())).thenAnswer(
          (_) async => const Err(
            ValidationFailure(
              'Neighbourhood not supported',
              code: 'unknown_neighbourhood',
            ),
          ),
        );
        return SearchResultsCubit(searchMechanics: searchMechanics);
      },
      act: (cubit) => cubit.search(query),
      expect: () => const [
        SearchResultsLoading(),
        SearchResultsError(
          query,
          'Neighbourhood not supported',
          code: 'unknown_neighbourhood',
        ),
      ],
    );
  });
}
