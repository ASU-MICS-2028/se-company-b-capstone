import 'package:autocare_mobile/app/theme/app_theme.dart';
import 'package:autocare_mobile/core/error/failures.dart';
import 'package:autocare_mobile/core/result/result.dart';
import 'package:autocare_mechanic/features/mechanic_app/domain/entities/job_request.dart';
import 'package:autocare_mechanic/features/mechanic_app/domain/repositories/job_requests_repository.dart';
import 'package:autocare_mechanic/features/mechanic_app/presentation/cubit/requests_cubit.dart';
import 'package:autocare_mechanic/features/mechanic_app/presentation/pages/requests_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import '../../../helpers/localized_material_app.dart';
import '../../../helpers/phone_size.dart';
import '../fixtures.dart';

class _MockRepository extends Mock implements JobRequestsRepository {}

const _nbsp = ' ';

void main() {
  late _MockRepository repo;
  late List<String> dialled;
  late int listingTaps;
  final now = DateTime.utc(2026, 12, 15, 10);

  final carWontStart = jobRequest(
    id: 12,
    createdAt: DateTime.utc(2026, 12, 15, 9, 48),
  );
  final flatTyre = jobRequest(
    id: 11,
    title: 'Flat tyre',
    neighbourhood: 'Labone',
    distanceKm: 1.7,
    source: RequestSource.driver,
    note: 'Rear left tyre, parked at Labone Junction.',
    createdAt: DateTime.utc(2026, 12, 15, 9, 56),
  );

  setUpAll(() => registerFallbackValue(DeclineReason.busy));

  setUp(() {
    repo = _MockRepository();
    dialled = [];
    listingTaps = 0;
    when(
      () => repo.getRequests(),
    ).thenAnswer((_) async => Success([flatTyre, carWontStart]));
  });

  Future<void> pump(
    WidgetTester tester, {
    Locale locale = const Locale('en'),
  }) async {
    usePhoneSize(tester);
    await tester.pumpWidget(
      localizedMaterialApp(
        locale: locale,
        theme: AppTheme.light(),
        home: BlocProvider(
          create: (_) => RequestsCubit(repo)..load(),
          child: RequestsPage(
            now: () => now,
            onOpenListing: () => listingTaps++,
            dial: (phone) async {
              dialled.add(phone);
              return true;
            },
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('M4 lists new requests with area, distance and age', (
    tester,
  ) async {
    await pump(tester);
    expect(find.text('Requests'), findsWidgets);
    expect(find.text('Jobs from drivers near you'), findsOneWidget);
    expect(find.text('NEW · 2'), findsOneWidget);
    expect(find.text('Flat tyre'), findsOneWidget);
    expect(find.text('Labone · 1.7 km away'), findsOneWidget);
    expect(find.text('4 min'), findsOneWidget);
    expect(find.text('Assigned by Nkenten · Osu · 0.6 km'), findsOneWidget);
    expect(find.text('12 min'), findsOneWidget);
    expect(find.text('Accept'), findsNWidgets(2));
  });

  testWidgets('M4e opens details without the driver number', (tester) async {
    await pump(tester);
    await tester.tap(find.text('Details').first);
    await tester.pumpAndSettle();
    expect(
      find.text('Note: "Rear left tyre, parked at Labone Junction."'),
      findsOneWidget,
    );
    expect(find.text('Car: Toyota Corolla 2025'), findsOneWidget);
    expect(
      find.text('Their number is shared once you accept.'),
      findsOneWidget,
    );
    expect(find.text('Hide details'), findsOneWidget);
  });

  testWidgets('M5 accepting shows the driver, Call driver and a confirmation', (
    tester,
  ) async {
    when(() => repo.accept(11)).thenAnswer(
      (_) async => Success(
        jobRequest(
          id: 11,
          title: 'Flat tyre',
          neighbourhood: 'Labone',
          distanceKm: 1.7,
          source: RequestSource.driver,
          status: RequestStatus.accepted,
          isDemo: false,
          createdAt: DateTime.utc(2026, 12, 15, 9, 56),
          driver: const RequestDriver(name: 'Ama', phone: '0200000000'),
        ),
      ),
    );
    await pump(tester);
    await tester.tap(find.text('Accept').first);
    await tester.pumpAndSettle();

    expect(find.text('ACCEPTED'), findsOneWidget);
    expect(find.text('NEW · 1'), findsOneWidget);
    expect(find.text('Driver: Ama · 0200000000'), findsOneWidget);
    expect(find.text('Accepted. Call Ama to confirm.'), findsOneWidget);

    await tester.tap(find.text('Call driver'));
    await tester.pumpAndSettle();
    expect(dialled, ['0200000000']);
  });

  testWidgets('Call driver on a demo request shows the demo dialog instead', (
    tester,
  ) async {
    when(() => repo.getRequests()).thenAnswer(
      (_) async => Success([
        jobRequest(
          id: 11,
          status: RequestStatus.accepted,
          driver: const RequestDriver(name: 'Ama'),
        ),
      ]),
    );
    await pump(tester);
    expect(find.text('Driver: Ama'), findsOneWidget);
    await tester.tap(find.text('Call driver'));
    await tester.pumpAndSettle();
    expect(
      find.textContaining('Demo request, made up for testing'),
      findsOneWidget,
    );
    expect(dialled, isEmpty);
  });

  testWidgets('Call driver on a real request without a phone says so', (
    tester,
  ) async {
    when(() => repo.getRequests()).thenAnswer(
      (_) async => Success([
        jobRequest(
          id: 11,
          status: RequestStatus.accepted,
          isDemo: false,
          driver: const RequestDriver(name: 'Ama'),
        ),
      ]),
    );
    await pump(tester);
    await tester.tap(find.text('Call driver'));
    await tester.pumpAndSettle();
    expect(
      find.textContaining("This driver didn't add a phone number"),
      findsOneWidget,
    );
    expect(find.textContaining('Demo request'), findsNothing);
    expect(dialled, isEmpty);
  });

  testWidgets('M6 declines with an optional reason', (tester) async {
    when(() => repo.decline(12, DeclineReason.busy)).thenAnswer(
      (_) async => Success(jobRequest(id: 12, status: RequestStatus.declined)),
    );
    await pump(tester);
    await tester.tap(find.text('Decline').last);
    await tester.pumpAndSettle();

    expect(find.text('Decline this job?'), findsOneWidget);
    expect(
      find.text("Optional: tell us why. The driver isn't told."),
      findsOneWidget,
    );
    await tester.tap(find.text('Busy right now'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Decline job'));
    await tester.pumpAndSettle();

    verify(() => repo.decline(12, DeclineReason.busy)).called(1);
    expect(find.text("Car won't start"), findsNothing);
    expect(find.text('Job declined.'), findsOneWidget);
  });

  testWidgets('closing the decline sheet declines nothing', (tester) async {
    await pump(tester);
    await tester.tap(find.text('Decline').first);
    await tester.pumpAndSettle();
    await tester.tapAt(const Offset(180, 60));
    await tester.pumpAndSettle();
    verifyNever(() => repo.decline(any(), any()));
  });

  testWidgets('M7 shows the empty state with a way to My listing', (
    tester,
  ) async {
    when(
      () => repo.getRequests(),
    ).thenAnswer((_) async => const Success(<JobRequest>[]));
    await pump(tester);
    expect(find.text('No requests right now'), findsOneWidget);
    expect(
      find.text('Keep your availability up to date so drivers can find you.'),
      findsOneWidget,
    );
    await tester.tap(find.text('Update availability'));
    expect(listingTaps, 1);
  });

  testWidgets('a failed load offers Retry', (tester) async {
    when(
      () => repo.getRequests(),
    ).thenAnswer((_) async => const Err(NetworkFailure()));
    await pump(tester);
    expect(find.text('Retry'), findsOneWidget);
    when(
      () => repo.getRequests(),
    ).thenAnswer((_) async => Success([carWontStart]));
    await tester.tap(find.text('Retry'));
    await tester.pumpAndSettle();
    expect(find.text("Car won't start"), findsOneWidget);
  });

  testWidgets('French at phone width, with no overflow', (tester) async {
    await pump(tester, locale: const Locale('fr'));
    expect(find.text('Demandes'), findsWidgets);
    expect(find.text('NOUVELLES · 2'), findsOneWidget);
    expect(find.text('Labone · à 1,7${_nbsp}km'), findsOneWidget);
    expect(
      find.text('Attribuée par Nkenten · Osu · 0,6${_nbsp}km'),
      findsOneWidget,
    );
    expect(find.text('Accepter'), findsNWidgets(2));

    await tester.tap(find.text('Refuser').first);
    await tester.pumpAndSettle();
    expect(find.text('Refuser cette demande$_nbsp?'), findsOneWidget);
    expect(find.text('Je ne fais pas ce type de travail'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
