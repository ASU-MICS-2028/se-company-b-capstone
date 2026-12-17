import 'package:autocare_mobile/app/theme/app_theme.dart';
import 'package:autocare_mobile/core/error/failures.dart';
import 'package:autocare_mobile/core/result/result.dart';
import 'package:autocare_mobile/core/widgets/app_tag.dart';
import 'package:autocare_mobile/features/mechanics/domain/entities/availability.dart';
import 'package:autocare_mobile/features/mechanics/domain/entities/geo_point.dart';
import 'package:autocare_mobile/features/mechanics/domain/entities/search_query.dart';
import 'package:autocare_mobile/features/mechanics/domain/entities/search_results.dart';
import 'package:autocare_mobile/features/mechanics/domain/entities/service_request.dart';
import 'package:autocare_mobile/features/mechanics/domain/usecases/get_current_location.dart';
import 'package:autocare_mobile/features/mechanics/domain/usecases/get_search_options.dart';
import 'package:autocare_mobile/features/mechanics/domain/usecases/request_service.dart';
import 'package:autocare_mobile/features/mechanics/domain/usecases/search_mechanics.dart';
import 'package:autocare_mobile/features/mechanics/presentation/cubit/find_mechanic_cubit.dart';
import 'package:autocare_mobile/features/mechanics/presentation/cubit/request_service_cubit.dart';
import 'package:autocare_mobile/features/mechanics/presentation/cubit/search_results_cubit.dart';
import 'package:autocare_mobile/features/mechanics/presentation/pages/find_mechanic_page.dart';
import 'package:autocare_mobile/features/mechanics/presentation/pages/search_results_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import '../fixtures.dart';
import '../../../helpers/localized_material_app.dart';
import '../../../helpers/phone_size.dart';
import '../../../helpers/a11y.dart';

class _MockGetSearchOptions extends Mock implements GetSearchOptions {}

class _MockSearchMechanics extends Mock implements SearchMechanics {}

class _MockGetCurrentLocation extends Mock implements GetCurrentLocation {}

class _MockRequestService extends Mock implements RequestService {}

const query = SearchQuery(serviceId: 'brake_service', neighbourhood: 'Osu');

void main() {
  setUpAll(() {
    registerFallbackValue(query);
    registerFallbackValue(
      const ServiceRequest(mechanicId: 'M01', serviceId: 'brake_service'),
    );
  });

  group('F1 · Find a mechanic', () {
    late _MockGetSearchOptions getSearchOptions;

    setUp(() {
      getSearchOptions = _MockGetSearchOptions();
      when(() => getSearchOptions()).thenAnswer(
        (_) async => const Success(
          SearchOptions(
            services: [brakes, evHighVoltage],
            neighbourhoods: ['Osu', 'Labone'],
          ),
        ),
      );
    });

    Future<List<(SearchQuery, String)>> pumpPage(WidgetTester tester) async {
      final searches = <(SearchQuery, String)>[];
      await tester.pumpWidget(
        localizedMaterialApp(
          theme: AppTheme.light(),
          home: BlocProvider(
            create: (_) =>
                FindMechanicCubit(getSearchOptions: getSearchOptions)..load(),
            child: FindMechanicPage(
              onSearch: (q, label) => searches.add((q, label)),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      return searches;
    }

    testWidgets('searches once a service and a neighbourhood are chosen', (
      tester,
    ) async {
      final searches = await pumpPage(tester);
      expect(find.text('Find a mechanic'), findsOneWidget);

      await tester.tap(find.text('Search'));
      expect(searches, isEmpty, reason: 'nothing chosen yet');

      await tester.tap(find.byKey(const Key('service-picker')));
      await tester.pumpAndSettle();
      await expectAccessible(tester);
      await tester.tap(find.text('Brake service'));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const Key('neighbourhood-field')),
        'Osu',
      );
      await tester.tap(find.text('20 km'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Search'));

      expect(searches, [
        (
          const SearchQuery(
            serviceId: 'brake_service',
            neighbourhood: 'Osu',
            radiusKm: 20,
          ),
          'Brake service',
        ),
      ]);
    });

    testWidgets('lists services that cannot be searched, but disabled', (
      tester,
    ) async {
      await pumpPage(tester);
      await tester.tap(find.byKey(const Key('service-picker')));
      await tester.pumpAndSettle();
      await expectAccessible(tester);

      expect(find.text('Not available to search yet'), findsOneWidget);
      final handle = tester.ensureSemantics();
      expect(
        tester.getSemantics(
          find
              .ancestor(
                of: find.text('EV high-voltage'),
                matching: find.byType(Semantics),
              )
              .first,
        ),
        isSemantics(hasEnabledState: true, isEnabled: false),
        reason: 'announced as unavailable (NFR-04)',
      );
      handle.dispose();
      await tester.tap(find.text('EV high-voltage'));
      await tester.pumpAndSettle();

      expect(
        find.text('Not available to search yet'),
        findsOneWidget,
        reason: 'the sheet stays open',
      );
    });
  });

  group('F6 · Unknown neighbourhood', () {
    testWidgets('shows suggestions under the field and fills one in', (
      tester,
    ) async {
      final getSearchOptions = _MockGetSearchOptions();
      when(() => getSearchOptions()).thenAnswer(
        (_) async => const Success(
          SearchOptions(services: [brakes], neighbourhoods: ['Osu', 'Labone']),
        ),
      );
      final searches = <SearchQuery>[];
      await tester.pumpWidget(
        localizedMaterialApp(
          theme: AppTheme.light(),
          home: BlocProvider(
            create: (_) =>
                FindMechanicCubit(getSearchOptions: getSearchOptions)..load(),
            child: FindMechanicPage(onSearch: (q, _) => searches.add(q)),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await expectAccessible(tester);
      await tester.tap(find.byKey(const Key('service-picker')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Brake service'));
      await tester.pumpAndSettle();

      await tester.enterText(
        find.byKey(const Key('neighbourhood-field')),
        'Nkawkaw',
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Search'));
      await tester.pumpAndSettle();

      expect(searches, isEmpty);
      expect(
        find.text("We don't cover Nkawkaw yet. Did you mean one of these?"),
        findsOneWidget,
      );

      await tester.tap(find.widgetWithText(ActionChip, 'Labone'));
      await tester.pumpAndSettle();
      expect(find.textContaining("We don't cover"), findsNothing);

      await tester.tap(find.text('Search'));
      expect(searches.single.neighbourhood, 'Labone');
    });
  });

  group('F3 · Results', () {
    late _MockSearchMechanics searchMechanics;

    setUp(() => searchMechanics = _MockSearchMechanics());

    Future<void> pumpResults(
      WidgetTester tester, {
      Locale locale = const Locale('en'),
    }) async {
      await tester.pumpWidget(
        localizedMaterialApp(
          locale: locale,
          theme: AppTheme.light(),
          home: BlocProvider(
            create: (_) => SearchResultsCubit(
              searchMechanics: searchMechanics,
              query: query,
            )..search(query),
            child: const SearchResultsPage(serviceLabel: 'Brake service'),
          ),
        ),
      );
      await tester.pumpAndSettle();
    }

    testWidgets(
      'shows the best match, other options and a collapsed not-checked list',
      (tester) async {
        final now = DateTime.now();
        when(() => searchMechanics(any())).thenAnswer(
          (_) async => Success(
            SearchResults(
              radiusKm: 10,
              assessed: [
                match(reportedAt: now.subtract(const Duration(hours: 2))),
                match(
                  id: 'M02',
                  name: 'DEMO - Labone Brake & Tyre',
                  neighbourhood: 'Labone',
                  distanceKm: 1.7,
                  status: AvailabilityStatus.busy,
                  reportedAt: now.subtract(const Duration(hours: 3)),
                ),
              ],
              notAssessed: [
                match(
                  id: 'M04',
                  name: 'Cantonments Car Care',
                  isDemo: false,
                  verification: ServiceVerification.selfReported,
                ),
                match(
                  id: 'M05',
                  name: 'Adenta Auto Electricals',
                  isDemo: false,
                  verification: ServiceVerification.pending,
                ),
              ],
            ),
          ),
        );

        await pumpResults(tester);

        expect(find.text('Near Osu · within 10 km'), findsOneWidget);
        expect(find.text('BEST MATCH'), findsOneWidget);
        expect(find.text('Kojo Auto Works'), findsOneWidget);
        expect(find.text('Available · reported 2 h ago'), findsOneWidget);
        expect(find.text('OTHER OPTIONS'), findsOneWidget);
        expect(find.text('Labone · about 1.7 km'), findsOneWidget);
        expect(find.text('Busy · reported 3 h ago'), findsOneWidget);
        expect(find.text('DEMO'), findsNWidgets(2));

        expect(find.text('2 not checked for brake service'), findsOneWidget);
        expect(find.text('Not checked by Nkenten'), findsOneWidget);
        expect(find.text('Self-reported skills only'), findsNothing);
        expect(find.text('Cantonments Car Care'), findsNothing);
        await tester.tap(find.text('2 not checked for brake service'));
        await tester.pumpAndSettle();
        await expectAccessible(tester);
        expect(find.text('Cantonments Car Care'), findsOneWidget);
        expect(find.text('Adenta Auto Electricals'), findsOneWidget);
        expect(
          find.byWidgetPredicate(
            (w) => w is AppTag && w.kind == AppTagKind.selfReported,
          ),
          findsOneWidget,
        );
        expect(
          find.byWidgetPredicate(
            (w) => w is AppTag && w.kind == AppTagKind.pending,
          ),
          findsOneWidget,
        );
        expect(
          find.byWidgetPredicate(
            (w) => w is AppTag && w.kind == AppTagKind.assessed,
          ),
          findsNothing,
          reason: 'not-checked mechanics never look assessed',
        );
      },
    );

    testWidgets('reads in French: headings, distances and availability', (
      tester,
    ) async {
      usePhoneSize(tester);
      final now = DateTime.now();
      when(() => searchMechanics(any())).thenAnswer(
        (_) async => Success(
          SearchResults(
            radiusKm: 10,
            assessed: [
              match(reportedAt: now.subtract(const Duration(hours: 2))),
              match(
                id: 'M02',
                name: 'DEMO - Labone Brake & Tyre',
                neighbourhood: 'Labone',
                distanceKm: 1.7,
                status: AvailabilityStatus.busy,
                reportedAt: now.subtract(const Duration(hours: 3)),
              ),
            ],
            notAssessed: const [],
          ),
        ),
      );

      await pumpResults(tester, locale: const Locale('fr'));

      expect(find.text('Près de Osu · dans un rayon de 10 km'), findsOneWidget);
      expect(find.text('MEILLEUR CHOIX'), findsOneWidget);
      expect(find.text('Disponible · signalé il y a 2 h'), findsOneWidget);
      expect(find.text('AUTRES OPTIONS'), findsOneWidget);
      expect(find.text('Labone · environ 1,7 km'), findsOneWidget);
      expect(find.text('Occupé · signalé il y a 3 h'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('F4: offers the next radius and searches wider', (
      tester,
    ) async {
      when(() => searchMechanics(any())).thenAnswer((invocation) async {
        final q = invocation.positionalArguments.first as SearchQuery;
        return q.radiusKm == 10
            ? const Success(
                SearchResults(
                  radiusKm: 10,
                  assessed: [],
                  notAssessed: [],
                  suggestRadiusKm: 20,
                  message: 'No assessed mechanics here yet',
                ),
              )
            : Success(
                SearchResults(
                  radiusKm: 20,
                  assessed: [match(distanceKm: 12.4)],
                  notAssessed: const [],
                ),
              );
      });

      await pumpResults(tester);

      expect(find.text('No assessed mechanics here yet'), findsOneWidget);
      expect(
        find.text('No checked mechanic within 10 km of Osu.'),
        findsOneWidget,
      );
      expect(find.text('Change service or area'), findsOneWidget);

      await tester.tap(find.text('Search within 20 km'));
      await tester.pumpAndSettle();
      await expectAccessible(tester);

      expect(find.text('Near Osu · within 20 km'), findsOneWidget);
      expect(find.text('BEST MATCH'), findsOneWidget);
      expect(find.text('Osu · about 12.4 km'), findsOneWidget);
    });

    testWidgets('F5: at 40 km, says so and lists the not-checked mechanics', (
      tester,
    ) async {
      when(() => searchMechanics(any())).thenAnswer(
        (_) async => Success(
          SearchResults(
            radiusKm: 40,
            assessed: const [],
            notAssessed: [
              match(
                name: 'DEMO - Adenta Auto Electricals',
                verification: ServiceVerification.pending,
              ),
            ],
            message: 'No assessed brake service mechanics within 40 km yet',
          ),
        ),
      );

      await pumpResults(tester);

      expect(
        find.text('No assessed brake service mechanics within 40 km yet'),
        findsOneWidget,
      );
      expect(find.text('40 km is the widest search.'), findsOneWidget);
      expect(find.text('NOT CHECKED FOR BRAKE SERVICE'), findsOneWidget);
      expect(find.text('Adenta Auto Electricals'), findsOneWidget);
      expect(
        find.byWidgetPredicate(
          (w) => w is AppTag && w.kind == AppTagKind.pending,
        ),
        findsOneWidget,
      );
      expect(find.textContaining('Search within'), findsNothing);
    });

    testWidgets(
      'F5, not all-unavailable, when only an unchecked mechanic is unavailable',
      (tester) async {
        // Backend at 40 km: no checked mechanic, one self-reported one hidden
        // for being unavailable. hidden_unavailable is 1, but the message is F5.
        when(() => searchMechanics(any())).thenAnswer(
          (_) async => Success(
            SearchResults(
              radiusKm: 40,
              assessed: const [],
              notAssessed: [
                match(
                  name: 'Cantonments Car Care',
                  isDemo: false,
                  verification: ServiceVerification.selfReported,
                ),
              ],
              hiddenUnavailable: 1,
              message: 'No assessed brake service mechanics within 40 km yet',
            ),
          ),
        );

        await pumpResults(tester);

        expect(find.text('40 km is the widest search.'), findsOneWidget);
        expect(find.text('Cantonments Car Care'), findsOneWidget);
        expect(find.text('Include unavailable'), findsNothing);
        expect(
          find.textContaining('reported they are unavailable'),
          findsNothing,
        );
      },
    );

    testWidgets(
      'offers Include unavailable when everyone nearby is unavailable',
      (tester) async {
        when(() => searchMechanics(any())).thenAnswer((invocation) async {
          final q = invocation.positionalArguments.first as SearchQuery;
          return q.includeUnavailable
              ? Success(
                  SearchResults(
                    radiusKm: 10,
                    assessed: [match(status: AvailabilityStatus.unavailable)],
                    notAssessed: const [],
                  ),
                )
              : const Success(
                  SearchResults(
                    radiusKm: 10,
                    assessed: [],
                    notAssessed: [],
                    hiddenUnavailable: 2,
                    message: 'Mechanics nearby are currently unavailable',
                  ),
                );
        });

        await pumpResults(tester);

        expect(
          find.text('Mechanics nearby are currently unavailable'),
          findsOneWidget,
        );
        expect(
          find.text('Checked mechanics nearby reported they are unavailable.'),
          findsOneWidget,
          reason: 'no count: hidden_unavailable includes unchecked mechanics',
        );
        await tester.tap(find.text('Include unavailable'));
        await tester.pumpAndSettle();
        await expectAccessible(tester);

        expect(find.text('Unavailable'), findsOneWidget);
      },
    );

    testWidgets('F6 fallback: suggests neighbourhoods the server knows', (
      tester,
    ) async {
      when(() => searchMechanics(any())).thenAnswer((invocation) async {
        final q = invocation.positionalArguments.first as SearchQuery;
        return q.neighbourhood == 'Labone'
            ? Success(
                SearchResults(
                  radiusKm: 10,
                  assessed: [match(neighbourhood: 'Labone')],
                  notAssessed: const [],
                ),
              )
            : const Err(
                ValidationFailure(
                  'Unknown neighbourhood',
                  code: 'unknown_neighbourhood',
                  details: {
                    'suggestions': ['Osu', 'Labone'],
                  },
                ),
              );
      });

      await pumpResults(tester);
      expect(
        find.text("We don't cover Osu yet. Did you mean one of these?"),
        findsOneWidget,
      );

      await tester.tap(find.widgetWithText(ActionChip, 'Labone'));
      await tester.pumpAndSettle();
      await expectAccessible(tester);

      expect(find.text('Near Labone · within 10 km'), findsOneWidget);
      expect(find.text('Labone · about 0.0 km'), findsOneWidget);
    });

    testWidgets('shows an error and searches again on Retry', (tester) async {
      var calls = 0;
      when(() => searchMechanics(any())).thenAnswer((_) async {
        calls++;
        return calls == 1
            ? const Err(NetworkFailure('Unable to reach the server'))
            : Success(
                SearchResults(
                  radiusKm: 10,
                  assessed: [match()],
                  notAssessed: const [],
                ),
              );
      });

      await pumpResults(tester);
      expect(find.text('Unable to reach the server'), findsOneWidget);

      await tester.tap(find.text('Retry'));
      await tester.pumpAndSettle();
      await expectAccessible(tester);

      expect(find.text('Kojo Auto Works'), findsOneWidget);
      expect(calls, 2);
    });
  });

  group('F3 → F7, F11', () {
    testWidgets('a card opens the profile; Request service asks to confirm', (
      tester,
    ) async {
      final searchMechanics = _MockSearchMechanics();
      final requestService = _MockRequestService();
      when(() => searchMechanics(any())).thenAnswer(
        (_) async => Success(
          SearchResults(
            radiusKm: 10,
            assessed: [
              match(),
              match(id: 'M02', name: 'DEMO - Labone Brake & Tyre'),
            ],
            notAssessed: const [],
          ),
        ),
      );
      when(
        () => requestService(any()),
      ).thenAnswer((_) async => const Success(null));
      final opened = <String>[];
      final sent = <String>[];
      await tester.pumpWidget(
        localizedMaterialApp(
          theme: AppTheme.light(),
          home: MultiBlocProvider(
            providers: [
              BlocProvider(
                create: (_) => SearchResultsCubit(
                  searchMechanics: searchMechanics,
                  query: query,
                )..search(query),
              ),
              BlocProvider(
                create: (_) =>
                    RequestServiceCubit(requestService: requestService),
              ),
            ],
            child: SearchResultsPage(
              serviceLabel: 'Brake service',
              onOpenMechanic: opened.add,
              onRequestSent: (id, _, _) => sent.add(id),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await expectAccessible(tester);

      await tester.tap(find.text('Labone Brake & Tyre'));
      expect(opened, ['M02']);

      expect(find.text('Contact this garage'), findsNothing);
      expect(find.text('Request service'), findsOneWidget);
      await tester.tap(find.text('Request service'));
      await tester.pumpAndSettle();
      expect(find.text('Request brake service?'), findsOneWidget);
      expect(opened, ['M02'], reason: 'requesting does not open the profile');

      await tester.tap(find.text('Send request'));
      await tester.pumpAndSettle();
      verify(
        () => requestService(
          const ServiceRequest(
            mechanicId: 'M01',
            serviceId: 'brake_service',
            neighbourhood: 'Osu',
          ),
        ),
      ).called(1);
      expect(sent, ['M01']);
    });
  });

  group('F2 · Use my location', () {
    late _MockGetCurrentLocation getCurrentLocation;
    late List<(SearchQuery, String)> searches;

    Future<void> pumpAndChooseBrakes(WidgetTester tester) async {
      final getSearchOptions = _MockGetSearchOptions();
      when(() => getSearchOptions()).thenAnswer(
        (_) async => const Success(
          SearchOptions(services: [brakes], neighbourhoods: ['Osu']),
        ),
      );
      getCurrentLocation = _MockGetCurrentLocation();
      searches = [];
      await tester.pumpWidget(
        localizedMaterialApp(
          theme: AppTheme.light(),
          home: BlocProvider(
            create: (_) => FindMechanicCubit(
              getSearchOptions: getSearchOptions,
              getCurrentLocation: getCurrentLocation,
            )..load(),
            child: FindMechanicPage(
              onSearch: (q, label) => searches.add((q, label)),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('service-picker')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Brake service'));
      await tester.pumpAndSettle();
    }

    testWidgets('asks first; "Not now" never touches location', (tester) async {
      await pumpAndChooseBrakes(tester);

      await tester.tap(find.text('Use my location instead'));
      await tester.pumpAndSettle();
      await expectAccessible(tester);
      expect(find.text('Use your location for this search?'), findsOneWidget);
      expect(
        find.text('Used once for this search. Never saved or shared.'),
        findsOneWidget,
      );

      await tester.tap(find.text('Not now'));
      await tester.pumpAndSettle();
      verifyNever(() => getCurrentLocation());
      expect(searches, isEmpty);
    });

    testWidgets('"Use my location" searches from the position', (tester) async {
      await pumpAndChooseBrakes(tester);
      when(
        () => getCurrentLocation(),
      ).thenAnswer((_) async => const Success(GeoPoint(5.556, -0.182)));

      await tester.tap(find.text('Use my location instead'));
      await tester.pumpAndSettle();
      await expectAccessible(tester);
      await tester.tap(find.text('Use my location'));
      await tester.pumpAndSettle();

      expect(searches, [
        (
          const SearchQuery(
            serviceId: 'brake_service',
            neighbourhood: '',
            location: GeoPoint(5.556, -0.182),
          ),
          'Brake service',
        ),
      ]);
    });

    testWidgets('a refusal is explained, with typing as the way on', (
      tester,
    ) async {
      await pumpAndChooseBrakes(tester);
      when(() => getCurrentLocation()).thenAnswer(
        (_) async => const Err(
          LocationFailure(
            "Nkenten can't use your location. Type your neighbourhood instead.",
          ),
        ),
      );

      await tester.tap(find.text('Use my location instead'));
      await tester.pumpAndSettle();
      await expectAccessible(tester);
      await tester.tap(find.text('Use my location'));
      await tester.pumpAndSettle();

      expect(
        find.text(
          "Nkenten can't use your location. Type your neighbourhood instead.",
        ),
        findsOneWidget,
      );
      expect(searches, isEmpty);
    });

    testWidgets('results from a location say "Near you"', (tester) async {
      final searchMechanics = _MockSearchMechanics();
      const nearMe = SearchQuery(
        serviceId: 'brake_service',
        neighbourhood: '',
        location: GeoPoint(5.556, -0.182),
      );
      when(() => searchMechanics(any())).thenAnswer(
        (_) async => Success(
          SearchResults(
            radiusKm: 10,
            assessed: [match()],
            notAssessed: const [],
          ),
        ),
      );
      await tester.pumpWidget(
        localizedMaterialApp(
          theme: AppTheme.light(),
          home: BlocProvider(
            create: (_) => SearchResultsCubit(
              searchMechanics: searchMechanics,
              query: nearMe,
            )..search(nearMe),
            child: const SearchResultsPage(serviceLabel: 'Brake service'),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await expectAccessible(tester);

      expect(find.text('Near you · within 10 km'), findsOneWidget);
    });
  });
}
