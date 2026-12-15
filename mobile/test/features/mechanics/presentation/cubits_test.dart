import 'package:autocare_mobile/core/error/failures.dart';
import 'package:autocare_mobile/core/result/result.dart';
import 'package:autocare_mobile/features/mechanics/domain/entities/geo_point.dart';
import 'package:autocare_mobile/features/mechanics/domain/entities/search_query.dart';
import 'package:autocare_mobile/features/mechanics/domain/entities/search_results.dart';
import 'package:autocare_mobile/features/mechanics/domain/usecases/get_current_location.dart';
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

class _MockGetCurrentLocation extends Mock implements GetCurrentLocation {}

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
          error: NetworkFailure('offline'),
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

  group('FindMechanicCubit.submit', () {
    late FindMechanicCubit cubit;

    setUp(() async {
      final getSearchOptions = _MockGetSearchOptions();
      when(() => getSearchOptions()).thenAnswer(
        (_) async => const Success(
          SearchOptions(
            services: [brakes],
            neighbourhoods: ['Osu', 'Labone', 'Madina'],
          ),
        ),
      );
      cubit = FindMechanicCubit(getSearchOptions: getSearchOptions);
      await cubit.load();
      cubit.selectService('brake_service');
    });

    tearDown(() => cubit.close());

    test('sends the supported spelling of a known neighbourhood', () {
      cubit.setNeighbourhood('osu');
      expect(
        cubit.submit(),
        const SearchQuery(serviceId: 'brake_service', neighbourhood: 'Osu'),
      );
    });

    test('shows F6 with suggestions for a neighbourhood we do not cover', () {
      cubit.setNeighbourhood('Nkawkaw');

      expect(cubit.submit(), isNull);
      expect(cubit.state.unknownNeighbourhood, 'Nkawkaw');
      expect(cubit.state.neighbourhoodSuggestions, ['Osu', 'Labone', 'Madina']);

      cubit.setNeighbourhood('Labone'); // tapping a chip clears the message
      expect(cubit.state.unknownNeighbourhood, isNull);
      expect(cubit.state.neighbourhoodSuggestions, isEmpty);
    });
  });

  group('SearchResultsCubit', () {
    late _MockSearchMechanics searchMechanics;
    final results = SearchResults(
      radiusKm: 10,
      assessed: [match()],
      notAssessed: const [],
    );

    setUp(() => searchMechanics = _MockSearchMechanics());

    SearchResultsCubit build() =>
        SearchResultsCubit(searchMechanics: searchMechanics, query: query);

    blocTest<SearchResultsCubit, SearchResultsState>(
      'emits the results for the query',
      build: () {
        when(
          () => searchMechanics(any()),
        ).thenAnswer((_) async => Success(results));
        return build();
      },
      act: (cubit) => cubit.search(query),
      expect: () => [
        const SearchResultsLoading(query),
        SearchResultsLoaded(query, results),
      ],
    );

    blocTest<SearchResultsCubit, SearchResultsState>(
      'widens the same search to the suggested radius (F4)',
      build: () {
        when(
          () => searchMechanics(any()),
        ).thenAnswer((_) async => Success(results));
        return build();
      },
      act: (cubit) => cubit.widenTo(20),
      verify: (_) =>
          verify(() => searchMechanics(query.copyWith(radiusKm: 20))).called(1),
    );

    blocTest<SearchResultsCubit, SearchResultsState>(
      'can include unavailable mechanics',
      build: () {
        when(
          () => searchMechanics(any()),
        ).thenAnswer((_) async => Success(results));
        return build();
      },
      act: (cubit) => cubit.includeUnavailable(),
      verify: (_) => verify(
        () => searchMechanics(query.copyWith(includeUnavailable: true)),
      ).called(1),
    );

    blocTest<SearchResultsCubit, SearchResultsState>(
      'keeps the code and the suggestions for an unknown neighbourhood',
      build: () {
        when(() => searchMechanics(any())).thenAnswer(
          (_) async => const Err(
            ValidationFailure(
              'Unknown neighbourhood',
              code: 'unknown_neighbourhood',
              details: {
                'suggestions': ['Osu', 'Labone'],
              },
            ),
          ),
        );
        return build();
      },
      act: (cubit) => cubit.search(query),
      expect: () => const [
        SearchResultsLoading(query),
        SearchResultsError(
          query,
          ValidationFailure(
            'Unknown neighbourhood',
            code: 'unknown_neighbourhood',
            details: {
              'suggestions': ['Osu', 'Labone'],
            },
          ),
          suggestions: ['Osu', 'Labone'],
        ),
      ],
    );
  });

  group('FindMechanicCubit.useMyLocation (F2)', () {
    late _MockGetCurrentLocation getCurrentLocation;
    late FindMechanicCubit cubit;

    setUp(() async {
      final getSearchOptions = _MockGetSearchOptions();
      when(
        () => getSearchOptions(),
      ).thenAnswer((_) async => const Success(options));
      getCurrentLocation = _MockGetCurrentLocation();
      cubit = FindMechanicCubit(
        getSearchOptions: getSearchOptions,
        getCurrentLocation: getCurrentLocation,
      );
      await cubit.load();
    });

    tearDown(() => cubit.close());

    test('does nothing until a searchable service is chosen', () async {
      expect(cubit.state.canUseLocation, isFalse);
      expect(await cubit.useMyLocation(), isNull);
      verifyNever(() => getCurrentLocation());
    });

    test('searches from the position instead of a neighbourhood', () async {
      when(
        () => getCurrentLocation(),
      ).thenAnswer((_) async => const Success(GeoPoint(5.556, -0.182)));
      cubit
        ..selectService('brake_service')
        ..selectRadius(20);

      final query = await cubit.useMyLocation();

      expect(
        query,
        const SearchQuery(
          serviceId: 'brake_service',
          neighbourhood: '',
          radiusKm: 20,
          location: GeoPoint(5.556, -0.182),
        ),
      );
      expect(query!.originLabel, 'you');
      expect(cubit.state.locating, isFalse);
    });

    test('says why when the location cannot be used', () async {
      when(() => getCurrentLocation()).thenAnswer(
        (_) async => const Err(
          LocationFailure(
            "Nkenten can't use your location. Type your neighbourhood instead.",
            code: 'location_denied',
          ),
        ),
      );
      cubit.selectService('brake_service');

      expect(await cubit.useMyLocation(), isNull);
      expect(
        cubit.state.locationFailure?.message,
        "Nkenten can't use your location. Type your neighbourhood instead.",
      );

      cubit.setNeighbourhood('Osu');
      expect(cubit.state.locationFailure, isNull, reason: 'typing clears it');
    });
  });
}
