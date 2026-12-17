import 'package:autocare_mechanic/app/mechanic_router.dart';
import 'package:autocare_mechanic/app/mechanic_shell.dart';
import 'package:autocare_mechanic/features/mechanic_app/domain/repositories/job_requests_repository.dart';
import 'package:autocare_mechanic/features/mechanic_app/domain/repositories/my_listing_repository.dart';
import 'package:autocare_mechanic/features/mechanic_app/presentation/cubit/my_listing_cubit.dart';
import 'package:autocare_mechanic/features/mechanic_app/presentation/cubit/requests_cubit.dart';
import 'package:autocare_mechanic/features/mechanic_app/presentation/pages/invite_code_page.dart';
import 'package:autocare_mechanic/features/mechanic_app/presentation/pages/my_listing_page.dart';
import 'package:autocare_mechanic/features/mechanic_app/presentation/pages/requests_page.dart';
import 'package:autocare_mobile/app/app.dart';
import 'package:autocare_mobile/core/error/failures.dart';
import 'package:autocare_mobile/core/network/api_client.dart';
import 'package:autocare_mobile/core/result/result.dart';
import 'package:autocare_mobile/core/session/session_cubit.dart';
import 'package:autocare_mobile/core/storage/token_storage.dart';
import 'package:autocare_mobile/features/assistant/presentation/widgets/autocare_mascot_fab.dart';
import 'package:autocare_mobile/features/auth/domain/entities/auth_session_entity.dart';
import 'package:autocare_mobile/features/auth/domain/entities/user_entity.dart';
import 'package:autocare_mobile/features/auth/data/verification_api.dart';
import 'package:autocare_mobile/features/auth/domain/repositories/auth_repository.dart';
import 'package:autocare_mobile/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:autocare_mobile/features/auth/presentation/pages/forgot_password_page.dart';
import 'package:autocare_mobile/features/auth/presentation/pages/login_page.dart';
import 'package:autocare_mobile/features/auth/presentation/pages/wrong_app_page.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:mocktail/mocktail.dart';

import '../features/mechanic_app/fixtures.dart';

class _InMemoryTokenStorage implements TokenStorage {
  String? _token;

  @override
  Future<void> clearToken() async => _token = null;

  @override
  Future<String?> readToken() async => _token;

  @override
  Future<void> saveToken(String token) async => _token = token;
}

class _MockAuthRepository extends Mock implements AuthRepository {}

class _MockJobRequestsRepository extends Mock
    implements JobRequestsRepository {}

class _MockMyListingRepository extends Mock implements MyListingRepository {}

void main() {
  late SessionCubit sessionCubit;
  late _MockAuthRepository authRepository;
  late _MockMyListingRepository listingRepository;
  late _MockJobRequestsRepository requestsRepository;

  setUp(() {
    sessionCubit = SessionCubit(_InMemoryTokenStorage());
    authRepository = _MockAuthRepository();
    listingRepository = _MockMyListingRepository();
    requestsRepository = _MockJobRequestsRepository();
    when(
      () => requestsRepository.getRequests(),
    ).thenAnswer((_) async => Success([jobRequest()]));
    when(
      () => listingRepository.getListing(),
    ).thenAnswer((_) async => Success(listing()));
  });

  tearDown(() => sessionCubit.close());

  Future<GoRouter> pumpApp(WidgetTester tester) async {
    final router = MechanicRouter.create(
      sessionCubit: sessionCubit,
      verificationApiFactory: () => VerificationApi(
        ApiClient(
          client: MockClient((_) async => http.Response('{}', 200)),
          baseUrl: 'http://api.test',
        ),
      ),
      authBlocFactory: () =>
          AuthBloc(authRepository: authRepository, sessionCubit: sessionCubit),
      myListingCubitFactory: () => MyListingCubit(listingRepository),
      requestsCubitFactory: () => RequestsCubit(requestsRepository),
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      AutoCareApp(router: router, sessionCubit: sessionCubit),
    );
    await tester.pumpAndSettle();
    return router;
  }

  testWidgets('signed out, it opens on log-in with no sign-up', (tester) async {
    await sessionCubit.signedOut();
    await pumpApp(tester);

    expect(find.byType(LoginPage), findsOneWidget);
    expect(find.text('Create an account'), findsNothing);
    expect(find.textContaining('Mechanic?'), findsNothing);
    expect(find.bySemanticsLabel('Back'), findsNothing);
  });

  testWidgets('"Forgot password" opens the reset page; back returns', (
    tester,
  ) async {
    await sessionCubit.signedOut();
    await pumpApp(tester);

    final link = find.byKey(const Key('login_forgot_password_link'));
    await tester.ensureVisible(link);
    await tester.tap(link);
    await tester.pumpAndSettle();
    expect(find.byType(ForgotPasswordPage), findsOneWidget);

    await tester.tap(find.bySemanticsLabel('Back'));
    await tester.pumpAndSettle();
    expect(find.byType(ForgotPasswordPage), findsNothing);
    expect(find.byType(LoginPage), findsOneWidget);
  });

  testWidgets('a mechanic lands on My listing and switches tabs', (
    tester,
  ) async {
    await sessionCubit.signedIn(tokenFor('mechanic'));
    await pumpApp(tester);

    expect(find.byType(MechanicShell), findsOneWidget);
    expect(find.byType(MyListingPage), findsOneWidget);
    // The assistant is the driver app's; the mechanic tabs have no button.
    expect(find.byType(AutoCareMascotFab), findsNothing);

    await tester.tap(find.text('Requests'));
    await tester.pumpAndSettle();
    expect(find.byType(RequestsPage), findsOneWidget);
    expect(find.text("Car won't start"), findsOneWidget);

    await tester.tap(find.text('My listing'));
    await tester.pumpAndSettle();
    expect(find.byType(MyListingPage), findsOneWidget);

    await tester.tap(find.byTooltip('Log out'));
    await tester.pumpAndSettle();
    expect(find.byType(LoginPage), findsOneWidget);
  });

  testWidgets('a driver is pointed to the AutoCare app', (tester) async {
    await sessionCubit.signedIn(tokenFor('driver'));
    final router = await pumpApp(tester);

    expect(find.byType(WrongAppPage), findsOneWidget);
    expect(find.text('This app is for mechanics'), findsOneWidget);

    router.go(MechanicRoutes.requests);
    await tester.pumpAndSettle();
    expect(find.byType(RequestsPage), findsNothing);
    verifyNever(() => requestsRepository.getRequests());
    verifyNever(() => listingRepository.getListing());

    await tester.tap(find.text('Log out'));
    await tester.pumpAndSettle();
    expect(find.byType(LoginPage), findsOneWidget);
  });

  group('M0 · sign-in code (D-015)', () {
    const kojo = UserEntity(
      id: 7,
      fullName: 'Kojo Mensah',
      phone: '+233200000099',
      role: 'mechanic',
    );

    Future<void> openInviteFromLogIn(WidgetTester tester) async {
      await sessionCubit.restore();
      await pumpApp(tester);
      await tester.ensureVisible(find.byKey(const Key('login_invite_link')));
      await tester.tap(find.byKey(const Key('login_invite_link')));
      await tester.pumpAndSettle();
      expect(find.byType(InviteCodePage), findsOneWidget);
    }

    Future<void> fillAndSubmit(WidgetTester tester) async {
      await tester.enterText(
        find.byKey(const Key('invite_code_field')),
        'k7qm 2xwd 9hnp',
      );
      await tester.enterText(
        find.byKey(const Key('invite_password_field')),
        'Kojo-pass-2026',
      );
      await tester.ensureVisible(find.text('Set password and continue'));
      await tester.tap(find.text('Set password and continue'));
      await tester.pumpAndSettle();
    }

    testWidgets('a valid code sets the password and opens My listing', (
      tester,
    ) async {
      when(
        () => authRepository.acceptInvite(
          code: 'k7qm 2xwd 9hnp',
          password: 'Kojo-pass-2026',
        ),
      ).thenAnswer(
        (_) async => Success(
          AuthSessionEntity(
            accessToken: tokenFor('mechanic'),
            expiresIn: 604800,
            user: kojo,
          ),
        ),
      );

      await openInviteFromLogIn(tester);
      await fillAndSubmit(tester);

      expect(find.byType(MyListingPage), findsOneWidget);
      expect(sessionCubit.state.isMechanic, isTrue);
    });

    testWidgets('a used or expired code says to ask Nkenten for a new one', (
      tester,
    ) async {
      when(
        () => authRepository.acceptInvite(
          code: any(named: 'code'),
          password: any(named: 'password'),
        ),
      ).thenAnswer(
        (_) async => const Err(
          ValidationFailure('Invite expired', code: 'invite_expired'),
        ),
      );

      await openInviteFromLogIn(tester);
      await fillAndSubmit(tester);

      expect(find.byType(InviteCodePage), findsOneWidget);
      expect(
        find.text(
          'This code has expired or was already used. '
          'Ask Nkenten for a new one.',
        ),
        findsOneWidget,
      );
      expect(sessionCubit.state.isAuthenticated, isFalse);
    });

    testWidgets('an empty code or short password is not sent', (tester) async {
      await openInviteFromLogIn(tester);
      await tester.enterText(
        find.byKey(const Key('invite_password_field')),
        'short',
      );
      await tester.ensureVisible(find.text('Set password and continue'));
      await tester.tap(find.text('Set password and continue'));
      await tester.pumpAndSettle();

      expect(find.text('Enter the code from the text'), findsOneWidget);
      expect(
        find.text('Password must be at least 8 characters'),
        findsOneWidget,
      );
      verifyNever(
        () => authRepository.acceptInvite(
          code: any(named: 'code'),
          password: any(named: 'password'),
        ),
      );
    });
  });
}
