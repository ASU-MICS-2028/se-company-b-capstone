import 'package:autocare_mobile/app/theme/app_theme.dart';
import 'package:autocare_mobile/core/error/failures.dart';
import 'package:autocare_mobile/core/result/result.dart';
import 'package:autocare_mobile/core/widgets/app_tag.dart';
import 'package:autocare_mobile/features/mechanics/domain/entities/availability.dart';
import 'package:autocare_mobile/features/mechanics/domain/entities/mechanic_profile.dart';
import 'package:autocare_mobile/features/mechanics/domain/usecases/get_mechanic_profile.dart';
import 'package:autocare_mobile/features/mechanics/presentation/cubit/mechanic_profile_cubit.dart';
import 'package:autocare_mobile/features/mechanics/presentation/cubit/mechanic_profile_state.dart';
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

void main() {
  late _MockGetMechanicProfile getProfile;
  final now = DateTime(2026, 11, 23, 9);

  setUp(() => getProfile = _MockGetMechanicProfile());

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
    }) async {
      when(() => getProfile('M01')).thenAnswer((_) async => result);
      await tester.pumpWidget(
        localizedMaterialApp(
          theme: AppTheme.light(),
          home: BlocProvider(
            create: (_) => cubit()..load(),
            child: MechanicProfilePage(onBack: onBack, now: now),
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

    testWidgets('F8: a demo garage shows the demo dialog, no phone number', (
      tester,
    ) async {
      await pumpProfile(tester, Success(profile()));

      await tester.tap(find.text('Contact this garage'));
      await tester.pumpAndSettle();
      await expectAccessible(tester);

      expect(find.text('Contact Kojo Auto Works'), findsOneWidget);
      expect(find.textContaining('Demo garage, made up for testing'), findsOne);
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
      expect(find.text('Contact Kojo Auto Works'), findsNothing);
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
