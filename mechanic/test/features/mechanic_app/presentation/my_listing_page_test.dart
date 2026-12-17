import 'package:autocare_mobile/app/theme/app_theme.dart';
import 'package:autocare_mobile/core/error/failures.dart';
import 'package:autocare_mobile/core/result/result.dart';
import 'package:autocare_mechanic/features/mechanic_app/domain/entities/my_listing.dart';
import 'package:autocare_mechanic/features/mechanic_app/domain/repositories/my_listing_repository.dart';
import 'package:autocare_mechanic/features/mechanic_app/presentation/cubit/my_listing_cubit.dart';
import 'package:autocare_mechanic/features/mechanic_app/presentation/pages/my_listing_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import '../../../helpers/localized_material_app.dart';
import '../../../helpers/phone_size.dart';
import '../fixtures.dart';

class _MockRepository extends Mock implements MyListingRepository {}

void main() {
  late _MockRepository repository;

  setUpAll(() => registerFallbackValue(ReportableAvailability.busy));

  setUp(() => repository = _MockRepository());

  Future<void> pump(
    WidgetTester tester, {
    Locale locale = const Locale('en'),
    VoidCallback? onLogOut,
  }) async {
    usePhoneSize(tester);
    await tester.pumpWidget(
      localizedMaterialApp(
        locale: locale,
        theme: AppTheme.light(),
        home: BlocProvider(
          create: (_) => MyListingCubit(repository)..load(),
          child: MyListingPage(onLogOut: onLogOut ?? () {}),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('M1 shows the listing, its tags and when it was last updated', (
    tester,
  ) async {
    when(
      () => repository.getListing(),
    ).thenAnswer((_) async => Success(listing()));
    await pump(tester);

    expect(find.text('MY LISTING'), findsOneWidget);
    expect(find.text('DEMO - Kojo Auto Works'), findsOneWidget);
    expect(find.text('DEMO'), findsOneWidget);
    expect(find.text('Assessed by Nkenten'), findsOneWidget);
    expect(find.text('Can take a job today'), findsOneWidget);
    expect(find.textContaining('Last updated 23 Nov,'), findsOneWidget);
    expect(find.textContaining('"Availability unknown"'), findsOneWidget);
    expect(
      find.text("Drivers you accept will see this account's phone number."),
      findsOneWidget,
    );
  });

  testWidgets('a new listing says drivers can\'t find it yet', (tester) async {
    when(() => repository.getListing()).thenAnswer(
      (_) async => Success(
        listing(published: false, verification: ServiceVerification.pending),
      ),
    );
    await pump(tester);

    expect(find.textContaining("Drivers can't find you yet."), findsOneWidget);
    // The mechanic can still set their availability for when it goes live.
    expect(find.text('Update availability'), findsOneWidget);
  });

  testWidgets('a published listing has no "can\'t find you" banner', (
    tester,
  ) async {
    when(
      () => repository.getListing(),
    ).thenAnswer((_) async => Success(listing()));
    await pump(tester);

    expect(find.textContaining("Drivers can't find you yet."), findsNothing);
  });

  testWidgets('M2: Update availability saves and says what drivers now see', (
    tester,
  ) async {
    when(
      () => repository.getListing(),
    ).thenAnswer((_) async => Success(listing()));
    when(
      () => repository.reportAvailability('M12', ReportableAvailability.busy),
    ).thenAnswer((_) async => Success(DateTime.utc(2026, 12, 14, 9)));
    await pump(tester);

    await tester.tap(find.text('Busy'));
    await tester.pump();
    await tester.tap(find.text('Update availability'));
    await tester.pumpAndSettle();

    expect(
      find.text('Saved. Drivers now see "Busy · reported just now".'),
      findsOneWidget,
    );
    expect(find.text('Last updated just now.'), findsOneWidget);
    verify(
      () => repository.reportAvailability('M12', ReportableAvailability.busy),
    ).called(1);
  });

  testWidgets('M3: a paused listing explains why and can\'t be changed', (
    tester,
  ) async {
    when(() => repository.getListing()).thenAnswer(
      (_) async => Success(
        listing(paused: true, pausedReason: 'Two complaints about pricing'),
      ),
    );
    await pump(tester);

    expect(find.text('Suspended'), findsOneWidget);
    expect(
      find.textContaining('Drivers can\'t find you for now.'),
      findsOneWidget,
    );
    expect(
      find.textContaining('Reason: Two complaints about pricing'),
      findsOneWidget,
    );
    expect(
      find.text('Nkenten will contact you to hear your side.'),
      findsOneWidget,
    );

    await tester.tap(find.text('Busy'));
    await tester.ensureVisible(find.text('Update availability'));
    await tester.tap(find.text('Update availability'));
    await tester.pumpAndSettle();
    verifyNever(() => repository.reportAvailability(any(), any()));
  });

  testWidgets('a listing never reported asks the mechanic to set it', (
    tester,
  ) async {
    when(() => repository.getListing()).thenAnswer(
      (_) async => Success(
        MyListing(
          id: 'M13',
          name: 'Kojo Auto Works',
          neighbourhood: 'Osu',
          services: const [],
          reportedStatus: null,
          reportedAt: null,
          paused: false,
          pausedReason: null,
          isDemo: false,
        ),
      ),
    );
    await pump(tester);

    expect(find.text('Assessment pending'), findsOneWidget);
    expect(
      find.textContaining('You haven\'t set your availability yet'),
      findsOneWidget,
    );
  });

  testWidgets('an account with no linked listing is told to contact Nkenten', (
    tester,
  ) async {
    var loggedOut = false;
    when(() => repository.getListing()).thenAnswer(
      (_) async => const Err(
        ServerFailure('No listing', code: 'not_found', statusCode: 404),
      ),
    );
    await pump(tester, onLogOut: () => loggedOut = true);

    expect(
      find.text(
        'No listing is linked to this account yet. Please contact Nkenten.',
      ),
      findsOneWidget,
    );
    await tester.tap(find.text('Log out'));
    expect(loggedOut, isTrue);
  });

  testWidgets('M1–M3 fit a phone in French', (tester) async {
    when(() => repository.getListing()).thenAnswer(
      (_) async => Success(listing(paused: true, pausedReason: 'Réclamation')),
    );
    await pump(tester, locale: const Locale('fr'));

    expect(find.text('MA FICHE'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
