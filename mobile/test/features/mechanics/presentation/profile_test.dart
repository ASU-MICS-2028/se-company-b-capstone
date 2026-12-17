import 'package:autocare_mobile/app/theme/app_theme.dart';
import 'package:autocare_mobile/core/error/failures.dart';
import 'package:autocare_mobile/core/result/result.dart';
import 'package:autocare_mobile/core/widgets/app_button.dart';
import 'package:autocare_mobile/core/widgets/app_tag.dart';
import 'package:autocare_mobile/features/mechanics/domain/entities/availability.dart';
import 'package:autocare_mobile/features/mechanics/domain/entities/mechanic_profile.dart';
import 'package:autocare_mobile/features/mechanics/domain/entities/service_request.dart';
import 'package:autocare_mobile/features/mechanics/domain/usecases/get_mechanic_profile.dart';
import 'package:autocare_mobile/features/mechanics/domain/usecases/request_service.dart';
import 'package:autocare_mobile/features/mechanics/presentation/cubit/mechanic_profile_cubit.dart';
import 'package:autocare_mobile/features/mechanics/presentation/cubit/mechanic_profile_state.dart';
import 'package:autocare_mobile/features/mechanics/presentation/cubit/request_service_cubit.dart';
import 'package:autocare_mobile/features/mechanics/presentation/pages/mechanic_profile_page.dart';
import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import '../fixtures.dart';
import '../../../helpers/localized_material_app.dart';
import '../../../helpers/a11y.dart';

class _MockGetMechanicProfile extends Mock implements GetMechanicProfile {}

class _MockRequestService extends Mock implements RequestService {}

void main() {
  late _MockGetMechanicProfile getProfile;
  late _MockRequestService requestService;
  final now = DateTime(2026, 11, 23, 9);

  setUpAll(
    () => registerFallbackValue(
      const ServiceRequest(mechanicId: 'M01', serviceId: 'brake_service'),
    ),
  );

  setUp(() {
    getProfile = _MockGetMechanicProfile();
    requestService = _MockRequestService();
  });

  MechanicProfileCubit cubit() =>
      MechanicProfileCubit(getMechanicProfile: getProfile, mechanicId: 'M01');

  group('MechanicProfileCubit', () {
    blocTest<MechanicProfileCubit, MechanicProfileState>(
      'loads the profile',
      setUp: () => when(
        () => getProfile('M01'),
      ).thenAnswer((_) async => Success(profile())),
      build: cubit,
      act: (c) => c.load(),
      expect: () => [MechanicProfileLoaded(profile())],
    );

    blocTest<MechanicProfileCubit, MechanicProfileState>(
      'F9: a 404 means the listing is not available',
      setUp: () => when(() => getProfile('M01')).thenAnswer(
        (_) async => const Err(
          ServerFailure(
            "This mechanic isn't available",
            code: 'not_found',
            statusCode: 404,
          ),
        ),
      ),
      build: cubit,
      act: (c) => c.load(),
      expect: () => [const MechanicProfileNotAvailable()],
    );

    blocTest<MechanicProfileCubit, MechanicProfileState>(
      'other failures can be retried',
      setUp: () => when(
        () => getProfile('M01'),
      ).thenAnswer((_) async => const Err(NetworkFailure('offline'))),
      build: cubit,
      act: (c) => c.load(),
      expect: () => [const MechanicProfileError(NetworkFailure('offline'))],
    );
  });

  group('Profile page', () {
    Future<void> pumpProfile(
      WidgetTester tester,
      Result<MechanicProfile> result, {
      VoidCallback? onBack,
      String? serviceId,
      void Function(String id, String name, bool isDemo)? onRequestSent,
    }) async {
      when(() => getProfile('M01')).thenAnswer((_) async => result);
      await tester.pumpWidget(
        localizedMaterialApp(
          theme: AppTheme.light(),
          home: MultiBlocProvider(
            providers: [
              BlocProvider(create: (_) => cubit()..load()),
              BlocProvider(
                create: (_) =>
                    RequestServiceCubit(requestService: requestService),
              ),
            ],
            child: MechanicProfilePage(
              onBack: onBack,
              now: now,
              serviceId: serviceId,
              serviceLabel: serviceId == null ? null : 'Brake service',
              neighbourhood: serviceId == null ? null : 'Osu',
              onRequestSent: onRequestSent,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
    }

    testWidgets('F7: shows checked skills apart from self-reported ones', (
      tester,
    ) async {
      await pumpProfile(
        tester,
        Success(profile(reportedAt: now.subtract(const Duration(hours: 2)))),
      );

      expect(find.text('Kojo Auto Works'), findsOneWidget);
      expect(find.text('DEMO'), findsOneWidget);
      expect(find.text('Osu · works within 10 km'), findsOneWidget);
      expect(
        find.text('Available · 2 h ago (not an arrival time)'),
        findsOneWidget,
      );
      expect(find.text('CHECKED BY NKENTEN'), findsOneWidget);
      expect(find.text('Oil and filter service'), findsOneWidget);
      expect(find.text('Brake service'), findsOneWidget);
      expect(
        find.text('Assessed 15 Nov 2026 by a Nkenten assessor.'),
        findsOneWidget,
      );

      // Unchecked skills stay collapsed, then each shows its own tag:
      // self-reported or pending, never one label for both.
      expect(find.text('2 more skills, not checked'), findsOneWidget);
      expect(find.text('Not checked by Nkenten yet'), findsOneWidget);
      expect(find.text('Self-reported by the mechanic'), findsNothing);
      expect(find.text('Diagnostics'), findsNothing);
      await tester.tap(find.text('2 more skills, not checked'));
      await tester.pumpAndSettle();
      await expectAccessible(tester);
      expect(find.text('Diagnostics'), findsOneWidget);
      expect(find.text('Electrical'), findsOneWidget);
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
    });

    testWidgets('F7: Request service and Call the garage, full width', (
      tester,
    ) async {
      await pumpProfile(tester, Success(profile()));

      final request = find.widgetWithText(AppButton, 'Request service');
      final call = find.widgetWithText(AppButton, 'Call the garage');
      expect(request, findsOneWidget);
      expect(call, findsOneWidget);
      expect(
        tester.widget<AppButton>(request).variant,
        AppButtonVariant.primary,
      );
      expect(
        tester.widget<AppButton>(call).variant,
        AppButtonVariant.secondary,
      );
      expect(tester.getSize(request).width, tester.getSize(call).width);
      expect(
        tester.getTopLeft(request).dy,
        lessThan(tester.getTopLeft(call).dy),
      );
      expect(find.text('Contact this garage'), findsNothing);
    });

    testWidgets(
      'F8: Call the garage on a demo shows the demo sheet, no phone',
      (tester) async {
        await pumpProfile(tester, Success(profile()));

        await tester.tap(find.text('Call the garage'));
        await tester.pumpAndSettle();
        await expectAccessible(tester);

        expect(find.text('Call Kojo Auto Works'), findsOneWidget);
        expect(
          find.text(
            'Demo garage, made up for testing. In the live app this opens your '
            'phone to call. A call is for questions only. It does not book a '
            'service.',
          ),
          findsOneWidget,
        );
        // No phone number anywhere in the sheet.
        expect(
          find.descendant(
            of: find.byType(BottomSheet),
            matching: find.textContaining(RegExp(r'\d{3}')),
          ),
          findsNothing,
        );

        await tester.tap(find.text('OK'));
        await tester.pumpAndSettle();
        expect(find.text('Call Kojo Auto Works'), findsNothing);
        verifyNever(() => requestService(any()));
      },
    );

    testWidgets('F11: confirms the searched service, then sends it (F12)', (
      tester,
    ) async {
      when(
        () => requestService(any()),
      ).thenAnswer((_) async => const Success(null));
      final sent = <(String, String, bool)>[];
      await pumpProfile(
        tester,
        Success(profile()),
        serviceId: 'brake_service',
        onRequestSent: (id, name, isDemo) => sent.add((id, name, isDemo)),
      );

      await tester.tap(find.text('Request service'));
      await tester.pumpAndSettle();
      await expectAccessible(tester);

      expect(find.text('Request brake service?'), findsOneWidget);
      expect(
        find.text(
          'Kojo Auto Works gets your request and accepts or declines it. '
          'You can follow it in My requests.',
        ),
        findsOneWidget,
      );
      expect(
        tester
            .widget<AppButton>(find.widgetWithText(AppButton, 'Not now'))
            .variant,
        AppButtonVariant.secondary,
      );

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
      expect(find.text('Send request'), findsNothing, reason: 'sheet closed');
      expect(sent, [('M01', 'DEMO - Kojo Auto Works', true)]);
    });

    testWidgets('F11: Not now sends nothing', (tester) async {
      await pumpProfile(tester, Success(profile()), serviceId: 'brake_service');

      await tester.tap(find.text('Request service'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Not now'));
      await tester.pumpAndSettle();

      expect(find.text('Request brake service?'), findsNothing);
      verifyNever(() => requestService(any()));
    });

    for (final (failure, message) in [
      (
        const NetworkFailure('Unable to reach the server'),
        'Unable to reach the server',
      ),
      (
        const ServerFailure('x', code: 'request_pending', statusCode: 409),
        'You already sent this garage a request. You will see its answer in '
            'My requests.',
      ),
      (
        const ServerFailure('x', code: 'listing_paused', statusCode: 409),
        "This garage isn't taking requests right now. Pick another mechanic.",
      ),
      (
        const ServerFailure('x', code: 'daily_limit', statusCode: 429),
        "You've sent 3 requests today. Please try again tomorrow.",
      ),
    ]) {
      testWidgets('F11: ${failure.code ?? 'offline'} keeps the sheet open', (
        tester,
      ) async {
        when(() => requestService(any())).thenAnswer((_) async => Err(failure));
        var sent = 0;
        await pumpProfile(
          tester,
          Success(profile()),
          serviceId: 'brake_service',
          onRequestSent: (_, _, _) => sent++,
        );

        await tester.tap(find.text('Request service'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Send request'));
        await tester.pumpAndSettle();
        await expectAccessible(tester);

        expect(find.text(message), findsOneWidget);
        expect(find.text('Request brake service?'), findsOneWidget);
        expect(sent, 0);
      });
    }

    testWidgets('without a search, the driver picks one of its services', (
      tester,
    ) async {
      when(
        () => requestService(any()),
      ).thenAnswer((_) async => const Success(null));
      await pumpProfile(tester, Success(profile()));

      await tester.tap(find.text('Request service'));
      await tester.pumpAndSettle();
      expect(find.text('What do you need?'), findsOneWidget);
      // Only this garage's services, checked and unchecked.
      expect(find.text('Diagnostics'), findsOneWidget);
      await tester.tap(find.text('Diagnostics'));
      await tester.pumpAndSettle();

      expect(find.text('Request diagnostics?'), findsOneWidget);
      await tester.tap(find.text('Send request'));
      await tester.pumpAndSettle();
      verify(
        () => requestService(
          const ServiceRequest(mechanicId: 'M01', serviceId: 'diagnostics'),
        ),
      ).called(1);
    });

    testWidgets('F9: an unavailable listing offers a way back', (tester) async {
      var backs = 0;
      await pumpProfile(
        tester,
        const Err(ServerFailure('gone', code: 'not_found', statusCode: 404)),
        onBack: () => backs++,
      );

      expect(find.text("This listing isn't available"), findsOneWidget);
      expect(
        find.text('It may be under review. Pick another mechanic.'),
        findsOneWidget,
      );
      await tester.tap(find.text('Back to results'));
      expect(backs, 1);
    });

    testWidgets('F10: unknown availability asks the driver to call first', (
      tester,
    ) async {
      await pumpProfile(
        tester,
        Success(
          profile(
            name: 'DEMO - East Legon Motors',
            status: AvailabilityStatus.unknown,
            reportedAt: now.subtract(const Duration(days: 3)),
          ),
        ),
      );

      expect(find.text('East Legon Motors'), findsOneWidget);
      expect(
        find.text('Availability unknown. Call before you go.'),
        findsOneWidget,
      );
      expect(find.textContaining('Available ·'), findsNothing);
    });

    testWidgets('shows an error and loads again on Retry', (tester) async {
      await pumpProfile(tester, const Err(NetworkFailure('offline')));
      expect(find.text('offline'), findsOneWidget);

      when(() => getProfile('M01')).thenAnswer((_) async => Success(profile()));
      await tester.tap(find.text('Retry'));
      await tester.pumpAndSettle();
      await expectAccessible(tester);
      expect(find.text('Kojo Auto Works'), findsOneWidget);
    });
  });
}
