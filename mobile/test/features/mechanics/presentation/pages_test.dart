import 'package:autocare_mobile/app/theme/app_theme.dart';
import 'package:autocare_mobile/core/error/failures.dart';
import 'package:autocare_mobile/core/result/result.dart';
import 'package:autocare_mobile/core/widgets/app_tag.dart';
import 'package:autocare_mobile/features/mechanics/domain/entities/availability.dart';
import 'package:autocare_mobile/features/mechanics/domain/entities/search_query.dart';
import 'package:autocare_mobile/features/mechanics/domain/entities/search_results.dart';
import 'package:autocare_mobile/features/mechanics/domain/usecases/get_search_options.dart';
import 'package:autocare_mobile/features/mechanics/domain/usecases/search_mechanics.dart';
import 'package:autocare_mobile/features/mechanics/presentation/cubit/find_mechanic_cubit.dart';
import 'package:autocare_mobile/features/mechanics/presentation/cubit/search_results_cubit.dart';
import 'package:autocare_mobile/features/mechanics/presentation/pages/find_mechanic_page.dart';
import 'package:autocare_mobile/features/mechanics/presentation/pages/search_results_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import '../fixtures.dart';

class _MockGetSearchOptions extends Mock implements GetSearchOptions {}

class _MockSearchMechanics extends Mock implements SearchMechanics {}

const query = SearchQuery(serviceId: 'brake_service', neighbourhood: 'Osu');

void main() {
  setUpAll(() => registerFallbackValue(query));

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
        MaterialApp(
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

  group('F3 · Results', () {
    late _MockSearchMechanics searchMechanics;

    setUp(() => searchMechanics = _MockSearchMechanics());

    Future<void> pumpResults(WidgetTester tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light(),
          home: BlocProvider(
            create: (_) =>
                SearchResultsCubit(searchMechanics: searchMechanics)
                  ..search(query),
            child: const SearchResultsPage(
              serviceLabel: 'Brake service',
              neighbourhood: 'Osu',
              radiusKm: 10,
            ),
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

    testWidgets('shows the agreed wording when nothing assessed is found', (
      tester,
    ) async {
      when(() => searchMechanics(any())).thenAnswer(
        (_) async => const Success(
          SearchResults(
            radiusKm: 10,
            assessed: [],
            notAssessed: [],
            suggestRadiusKm: 20,
            message: 'No assessed mechanics here yet',
          ),
        ),
      );

      await pumpResults(tester);

      expect(find.text('No assessed mechanics here yet'), findsOneWidget);
      expect(find.text('BEST MATCH'), findsNothing);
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

      expect(find.text('Kojo Auto Works'), findsOneWidget);
      expect(calls, 2);
    });
  });
}
