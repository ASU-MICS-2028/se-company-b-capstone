import 'package:autocare_mobile/app/theme/app_theme.dart';
import 'package:autocare_mobile/core/error/failures.dart';
import 'package:autocare_mobile/core/result/result.dart';
import 'package:autocare_mobile/core/widgets/app_button.dart';
import 'package:autocare_mobile/features/mechanics/domain/entities/service_request.dart';
import 'package:autocare_mobile/features/mechanics/domain/usecases/request_service.dart';
import 'package:autocare_mobile/features/mechanics/presentation/cubit/request_service_cubit.dart';
import 'package:autocare_mobile/features/mechanics/presentation/cubit/request_service_state.dart';
import 'package:autocare_mobile/features/mechanics/presentation/pages/request_sent_page.dart';
import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import '../../../helpers/a11y.dart';
import '../../../helpers/localized_material_app.dart';

class _MockRequestService extends Mock implements RequestService {}

void main() {
  const request = ServiceRequest(
    mechanicId: 'M01',
    serviceId: 'brake_service',
    neighbourhood: 'Osu',
  );
  late _MockRequestService requestService;

  setUp(() => requestService = _MockRequestService());

  group('RequestServiceCubit (F11)', () {
    blocTest<RequestServiceCubit, RequestServiceState>(
      'sends the request',
      setUp: () => when(
        () => requestService(request),
      ).thenAnswer((_) async => const Success(null)),
      build: () => RequestServiceCubit(requestService: requestService),
      act: (c) => c.send(request),
      expect: () => [const RequestServiceSending(), const RequestServiceSent()],
    );

    blocTest<RequestServiceCubit, RequestServiceState>(
      'a 409 can be shown, and a new sheet starts clean',
      setUp: () => when(() => requestService(request)).thenAnswer(
        (_) async => const Err(
          ServerFailure('x', code: 'request_pending', statusCode: 409),
        ),
      ),
      build: () => RequestServiceCubit(requestService: requestService),
      act: (c) async {
        await c.send(request);
        c.reset();
      },
      expect: () => [
        const RequestServiceSending(),
        const RequestServiceFailed(
          ServerFailure('x', code: 'request_pending', statusCode: 409),
        ),
        const RequestServiceIdle(),
      ],
    );
  });

  group('F12 · Request sent', () {
    testWidgets('says what happens next and offers both buttons', (
      tester,
    ) async {
      var backToMechanics = 0;
      await tester.pumpWidget(
        localizedMaterialApp(
          theme: AppTheme.light(),
          home: RequestSentPage(
            name: 'DEMO - Kojo Auto Works',
            isDemo: true,
            onBackToMechanics: () => backToMechanics++,
          ),
        ),
      );
      await tester.pumpAndSettle();
      await expectAccessible(tester);

      expect(find.text('Mechanic'), findsOneWidget);
      expect(find.text('Request sent'), findsOneWidget);
      expect(
        find.text(
          'Kojo Auto Works will accept or decline. '
          'You will see the answer in My requests.',
        ),
        findsOneWidget,
      );
      final back = find.widgetWithText(AppButton, 'Back to Mechanics');
      final call = find.widgetWithText(AppButton, 'Call the garage');
      expect(tester.widget<AppButton>(back).variant, AppButtonVariant.primary);
      expect(
        tester.widget<AppButton>(call).variant,
        AppButtonVariant.secondary,
      );

      await tester.tap(back);
      expect(backToMechanics, 1);

      // D-007: the demo sheet, never a number.
      await tester.tap(call);
      await tester.pumpAndSettle();
      await expectAccessible(tester);
      expect(find.text('Call Kojo Auto Works'), findsOneWidget);
      expect(find.textContaining('A call is for questions only'), findsOne);
    });

    testWidgets('View my requests comes first when offered', (tester) async {
      var viewed = 0;
      await tester.pumpWidget(
        localizedMaterialApp(
          theme: AppTheme.light(),
          home: RequestSentPage(
            name: 'Garage',
            isDemo: false,
            onBackToMechanics: () {},
            onViewRequests: () => viewed++,
          ),
        ),
      );
      await tester.pumpAndSettle();
      await expectAccessible(tester);
      final back = find.widgetWithText(AppButton, 'Back to Mechanics');
      expect(
        tester.widget<AppButton>(back).variant,
        AppButtonVariant.secondary,
      );
      await tester.tap(find.widgetWithText(AppButton, 'View my requests'));
      expect(viewed, 1);
    });
  });
}
