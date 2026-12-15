import 'package:autocare_mobile/app/app.dart';
import 'package:autocare_mobile/app/router/app_router.dart';
import 'package:autocare_mobile/app/router/app_shell.dart';
import 'package:autocare_mobile/core/comfort/app_language.dart';
import 'package:autocare_mobile/core/comfort/comfort_cubit.dart';
import 'package:autocare_mobile/core/comfort/comfort_state.dart';
import 'package:autocare_mobile/core/comfort/comfort_storage.dart';
import 'package:autocare_mobile/core/error/failures.dart';
import 'package:autocare_mobile/core/result/result.dart';
import 'package:autocare_mobile/core/session/session_cubit.dart';
import 'package:autocare_mobile/core/storage/token_storage.dart';
import 'package:autocare_mobile/features/auth/domain/entities/auth_session_entity.dart';
import 'package:autocare_mobile/features/auth/domain/entities/user_entity.dart';
import 'package:autocare_mobile/features/auth/domain/repositories/auth_repository.dart';
import 'package:autocare_mobile/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:autocare_mobile/features/auth/presentation/cubit/account_cubit.dart';
import 'package:autocare_mobile/features/vehicles/domain/repositories/vehicles_repository.dart';
import 'package:autocare_mobile/features/vehicles/presentation/bloc/add_vehicle_bloc.dart';
import 'package:autocare_mobile/features/vehicles/presentation/cubit/garage_cubit.dart';
import 'package:autocare_mobile/features/vehicles/presentation/cubit/vehicle_detail_cubit.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:mocktail/mocktail.dart';
import '../../../../helpers/phone_size.dart';

class _InMemoryTokenStorage implements TokenStorage {
  String? token;

  @override
  Future<void> clearToken() async => token = null;

  @override
  Future<String?> readToken() async => token;

  @override
  Future<void> saveToken(String value) async => token = value;
}

class _MockAuthRepository extends Mock implements AuthRepository {}

class _MockVehiclesRepository extends Mock implements VehiclesRepository {}

void main() {
  late _InMemoryTokenStorage tokenStorage;
  late SessionCubit sessionCubit;
  late ComfortCubit comfortCubit;
  late _MockAuthRepository authRepository;
  late _MockVehiclesRepository vehiclesRepository;

  const ama = UserEntity(
    id: 1,
    fullName: 'Ama Mensah',
    email: 'ama@example.com',
    role: 'driver',
  );

  const amaSession = AuthSessionEntity(
    accessToken: 'jwt-ama',
    expiresIn: 604800,
    user: ama,
  );

  GoRouter buildRouter({bool requireAuth = true}) {
    return AppRouter.create(
      sessionCubit: sessionCubit,
      requireAuth: requireAuth,
      authBlocFactory: () =>
          AuthBloc(authRepository: authRepository, sessionCubit: sessionCubit),
      accountCubitFactory: () => AccountCubit(
        authRepository: authRepository,
        sessionCubit: sessionCubit,
      ),
      garageCubitFactory: () => GarageCubit(vehiclesRepository),
      vehicleDetailCubitFactory: () => VehicleDetailCubit(vehiclesRepository),
      addVehicleBlocFactory: () => AddVehicleBloc(vehiclesRepository),
    );
  }

  setUp(() {
    tokenStorage = _InMemoryTokenStorage();
    sessionCubit = SessionCubit(tokenStorage);
    comfortCubit = ComfortCubit(InMemoryComfortStorage());
    authRepository = _MockAuthRepository();
    vehiclesRepository = _MockVehiclesRepository();

    when(
      () => vehiclesRepository.listVehicles(),
    ).thenAnswer((_) async => const Success([]));
    when(
      () => authRepository.getCurrentUser(),
    ).thenAnswer((_) async => const Success(ama));
  });

  tearDown(() async {
    await sessionCubit.close();
    await comfortCubit.close();
  });

  testWidgets(
    'A0 Welcome opens A5 Comfort settings sheet and updates toggles',
    (tester) async {
      await sessionCubit.restore();
      final router = buildRouter();
      addTearDown(router.dispose);

      await tester.pumpWidget(
        AutoCareApp(
          router: router,
          sessionCubit: sessionCubit,
          comfortCubit: comfortCubit,
        ),
      );
      await tester.pumpAndSettle();

      expect(
        find.text("Your car's record, and a mechanic you can trust"),
        findsOneWidget,
      );
      expect(find.text('Get started'), findsOneWidget);

      await tester.tap(find.text('Aa'));
      await tester.pumpAndSettle();

      expect(find.text('Make the app comfortable'), findsOneWidget);
      expect(find.text('Larger text'), findsOneWidget);
      expect(find.text('Dark mode'), findsOneWidget);
      expect(find.text('Read screens aloud'), findsNothing);

      await tester.tap(find.text('Dark mode'));
      await tester.pumpAndSettle();
      expect(comfortCubit.state.darkMode, isTrue);

      await tester.tap(find.text('Larger text'));
      await tester.pumpAndSettle();
      expect(comfortCubit.state.largerText, isTrue);

      await tester.ensureVisible(find.text('Done'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Done'));
      await tester.pumpAndSettle();
      expect(find.text('Make the app comfortable'), findsNothing);
    },
  );

  testWidgets(
    'AT-US01-1: valid sign-up logs in, shows A7 Account created, then enters Garage',
    (tester) async {
      await sessionCubit.restore();
      when(
        () => authRepository.register(
          fullName: 'Ama Mensah',
          email: 'ama@example.com',
          phone: null,
          phoneCountry: 'GH',
          password: 'password123',
        ),
      ).thenAnswer((_) async => const Success(amaSession));

      final router = buildRouter();
      addTearDown(router.dispose);

      await tester.pumpWidget(
        AutoCareApp(
          router: router,
          sessionCubit: sessionCubit,
          comfortCubit: comfortCubit,
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Get started'));
      await tester.pumpAndSettle();
      expect(find.text('Create an account'), findsOneWidget);

      await tester.enterText(
        find.byKey(const Key('signup_name_field')),
        'Ama Mensah',
      );
      await tester.enterText(
        find.byKey(const Key('signup_contact_field')),
        'ama@example.com',
      );
      await tester.enterText(
        find.byKey(const Key('signup_password_field')),
        'password123',
      );

      await tester.ensureVisible(find.text('Create account'));
      await tester.tap(find.text('Create account'));
      await tester.pumpAndSettle();

      expect(tokenStorage.token, 'jwt-ama');
      expect(find.text("You're in, Ama"), findsOneWidget);

      await tester.tap(find.text('Continue'));
      await tester.pumpAndSettle();

      expect(find.byType(AppShell), findsOneWidget);
      expect(find.text('Add your first car'), findsOneWidget);
    },
  );

  testWidgets('AT-US01-2: duplicate email shows exact error banner', (
    tester,
  ) async {
    await sessionCubit.restore();
    when(
      () => authRepository.register(
        fullName: any(named: 'fullName'),
        email: any(named: 'email'),
        phone: any(named: 'phone'),
        phoneCountry: any(named: 'phoneCountry'),
        password: any(named: 'password'),
      ),
    ).thenAnswer(
      (_) async => const Err(
        ValidationFailure(
          'An account with this email exists',
          code: 'account_exists',
          details: {'field': 'email'},
        ),
      ),
    );

    final router = buildRouter();
    addTearDown(router.dispose);

    await tester.pumpWidget(
      AutoCareApp(
        router: router,
        sessionCubit: sessionCubit,
        comfortCubit: comfortCubit,
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Get started'));
    await tester.pumpAndSettle();

    await tester.enterText(
      find.byKey(const Key('signup_name_field')),
      'Ama Mensah',
    );
    await tester.enterText(
      find.byKey(const Key('signup_contact_field')),
      'ama@example.com',
    );
    await tester.enterText(
      find.byKey(const Key('signup_password_field')),
      'password123',
    );

    await tester.ensureVisible(find.text('Create account'));
    await tester.tap(find.text('Create account'));
    await tester.pumpAndSettle();

    expect(find.text('An account with this email exists'), findsOneWidget);
    expect(sessionCubit.state.isAuthenticated, isFalse);
  });

  testWidgets(
    'AT-US01-3: local Ghana phone uses GH picker and shows exact duplicate phone message',
    (tester) async {
      await sessionCubit.restore();
      when(
        () => authRepository.register(
          fullName: 'Ama Mensah',
          email: null,
          phone: '020 000 0001',
          phoneCountry: 'GH',
          password: 'password123',
        ),
      ).thenAnswer(
        (_) async => const Err(
          ValidationFailure(
            'An account with this phone number exists',
            code: 'account_exists',
            details: {'field': 'phone'},
          ),
        ),
      );

      final router = buildRouter();
      addTearDown(router.dispose);

      await tester.pumpWidget(
        AutoCareApp(
          router: router,
          sessionCubit: sessionCubit,
          comfortCubit: comfortCubit,
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Get started'));
      await tester.pumpAndSettle();

      expect(
        find.text('e.g. 024 123 4567 or +233 24 123 4567'),
        findsOneWidget,
      );

      await tester.enterText(
        find.byKey(const Key('signup_name_field')),
        'Ama Mensah',
      );
      await tester.enterText(
        find.byKey(const Key('signup_contact_field')),
        '020 000 0001',
      );
      await tester.enterText(
        find.byKey(const Key('signup_password_field')),
        'password123',
      );

      await tester.ensureVisible(find.text('Create account'));
      await tester.tap(find.text('Create account'));
      await tester.pumpAndSettle();

      expect(
        find.text('An account with this phone number exists'),
        findsOneWidget,
      );
      verify(
        () => authRepository.register(
          fullName: 'Ama Mensah',
          email: null,
          phone: '020 000 0001',
          phoneCountry: 'GH',
          password: 'password123',
        ),
      ).called(1);
    },
  );

  testWidgets(
    'A1/A2 Log in shows error banner on failure and enters Garage on success',
    (tester) async {
      await sessionCubit.restore();
      when(
        () => authRepository.login(login: 'ama@example.com', password: 'wrong'),
      ).thenAnswer(
        (_) async => const Err(
          AuthFailure(
            'Incorrect email, phone number or password',
            code: 'invalid_credentials',
          ),
        ),
      );
      when(
        () => authRepository.login(
          login: 'ama@example.com',
          password: 'password123',
        ),
      ).thenAnswer((_) async => const Success(amaSession));

      final router = buildRouter();
      addTearDown(router.dispose);

      await tester.pumpWidget(
        AutoCareApp(
          router: router,
          sessionCubit: sessionCubit,
          comfortCubit: comfortCubit,
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.textContaining('Already registered?'));
      await tester.pumpAndSettle();
      expect(find.text('Welcome back'), findsOneWidget);

      await tester.enterText(
        find.byKey(const Key('login_identifier_field')),
        'ama@example.com',
      );
      await tester.enterText(
        find.byKey(const Key('login_password_field')),
        'wrong',
      );
      await tester.tap(find.text('Log in'));
      await tester.pumpAndSettle();

      expect(
        find.text('Incorrect email, phone number or password'),
        findsOneWidget,
      );

      await tester.enterText(
        find.byKey(const Key('login_password_field')),
        'password123',
      );
      await tester.tap(find.text('Log in'));
      await tester.pumpAndSettle();

      expect(find.byType(AppShell), findsOneWidget);
    },
  );

  testWidgets('G4 Account shows profile, toggles comfort, and logs out', (
    tester,
  ) async {
    await sessionCubit.signedIn('jwt-ama');
    final router = buildRouter();
    addTearDown(router.dispose);

    await tester.pumpWidget(
      AutoCareApp(
        router: router,
        sessionCubit: sessionCubit,
        comfortCubit: comfortCubit,
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Account'));
    await tester.pumpAndSettle();

    expect(find.text('AM'), findsOneWidget);
    expect(find.text('Ama Mensah'), findsOneWidget);
    expect(find.text('ama@example.com · Driver'), findsOneWidget);
    expect(find.text('COMFORT'), findsOneWidget);

    await tester.scrollUntilVisible(find.text('Reduce motion'), 200);
    await tester.tap(find.text('Reduce motion'));
    await tester.pumpAndSettle();
    expect(comfortCubit.state.reduceMotion, isTrue);

    await tester.scrollUntilVisible(find.text('YOUR DATA'), 200);
    expect(find.text('YOUR DATA'), findsOneWidget);

    await tester.scrollUntilVisible(find.text('Log out'), 200);
    await tester.tap(find.text('Log out'));
    await tester.pumpAndSettle();

    expect(sessionCubit.state.isAuthenticated, isFalse);
    expect(find.text('Get started'), findsOneWidget);
  });

  for (final allowRestore in [false, true]) {
    testWidgets(
      'AC-06 confirms deletion with restoration set to $allowRestore',
      (tester) async {
        const password = 'Demo-pass-2026';
        var accepted = false;
        when(
          () => authRepository.deleteAccount(
            password: password,
            allowRestore: allowRestore,
          ),
        ).thenAnswer(
          (_) async => accepted
              ? const Success<void>(null)
              : const Err<void>(
                  ValidationFailure(
                    'Incorrect password',
                    code: 'incorrect_password',
                  ),
                ),
        );
        await sessionCubit.signedIn('jwt-ama');
        final router = buildRouter();
        addTearDown(router.dispose);
        await tester.pumpWidget(
          AutoCareApp(
            router: router,
            sessionCubit: sessionCubit,
            comfortCubit: comfortCubit,
          ),
        );
        await tester.pumpAndSettle();
        await tester.tap(find.text('Account'));
        await tester.pumpAndSettle();
        final action = find.text('Delete your account');
        await tester.scrollUntilVisible(action, 150);
        await tester.tap(action);
        await tester.pumpAndSettle();
        await tester.tap(find.text('Cancel'));
        await tester.pumpAndSettle();
        verifyNever(
          () => authRepository.deleteAccount(
            password: any(named: 'password'),
            allowRestore: any(named: 'allowRestore'),
          ),
        );
        expect(sessionCubit.state.isAuthenticated, isTrue);

        await tester.tap(action);
        await tester.pumpAndSettle();
        if (!allowRestore) {
          await tester.tap(find.byType(SwitchListTile));
          await tester.pumpAndSettle();
        }
        await tester.enterText(find.byType(TextField), password);
        await tester.pumpAndSettle();
        final confirm = find.text(
          allowRestore ? 'Schedule deletion' : 'Delete permanently',
        );
        await tester.tap(confirm);
        await tester.pumpAndSettle();
        expect(find.text('Incorrect password'), findsOneWidget);
        expect(sessionCubit.state.isAuthenticated, isTrue);

        accepted = true;
        await tester.tap(confirm);
        await tester.pumpAndSettle();
        expect(
          find.text(
            allowRestore ? 'Account deletion scheduled' : 'Account deleted',
          ),
          findsOneWidget,
        );
        await tester.tap(find.widgetWithText(TextButton, 'Log in'));
        await tester.pumpAndSettle();
        expect(tokenStorage.token, isNull);
        expect(router.routeInformationProvider.value.uri.path, AppRoutes.login);
      },
    );
  }

  testWidgets('AC-06 restores a pending account only on explicit action', (
    tester,
  ) async {
    const email = 'ama@example.com';
    const password = 'Demo-pass-2026';
    when(
      () => authRepository.login(login: email, password: password),
    ).thenAnswer(
      (_) async => const Err(
        ValidationFailure(
          'This account is scheduled for deletion',
          code: 'account_pending_deletion',
        ),
      ),
    );
    when(
      () => authRepository.login(
        login: email,
        password: password,
        restoreAccount: true,
      ),
    ).thenAnswer((_) async => const Success(amaSession));

    await sessionCubit.restore();
    final router = buildRouter();
    addTearDown(router.dispose);
    await tester.pumpWidget(
      AutoCareApp(
        router: router,
        sessionCubit: sessionCubit,
        comfortCubit: comfortCubit,
      ),
    );
    router.go(AppRoutes.login);
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const Key('login_identifier_field')),
      email,
    );
    await tester.enterText(
      find.byKey(const Key('login_password_field')),
      password,
    );
    await tester.tap(find.text('Log in'));
    await tester.pumpAndSettle();
    expect(sessionCubit.state.isAuthenticated, isFalse);
    await tester.tap(find.text('Restore account'));
    await tester.pumpAndSettle();
    expect(sessionCubit.state.isAuthenticated, isTrue);
    expect(tokenStorage.token, 'jwt-ama');
  });

  testWidgets(
    'Larger text scales 1.0x up to 1.2x and never shrinks a 1.5x system text scale',
    (tester) async {
      await sessionCubit.restore();
      await comfortCubit.setLargerText(true);
      final router = buildRouter();
      addTearDown(router.dispose);

      // 1.0x system scale -> bumped to 1.2x
      tester.platformDispatcher.textScaleFactorTestValue = 1.0;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

      await tester.pumpWidget(
        AutoCareApp(
          router: router,
          sessionCubit: sessionCubit,
          comfortCubit: comfortCubit,
        ),
      );
      await tester.pumpAndSettle();

      final scaledAtDefault = MediaQuery.textScalerOf(
        tester.element(find.text('Get started')),
      ).scale(1.0);
      expect(scaledAtDefault, closeTo(1.2, 0.001));

      // 1.5x system scale -> stays at 1.5x (never shrunk down to 1.2x)
      tester.platformDispatcher.textScaleFactorTestValue = 1.5;
      await tester.pumpAndSettle();

      final scaledAtHighSystem = MediaQuery.textScalerOf(
        tester.element(find.text('Get started')),
      ).scale(1.0);
      expect(scaledAtHighSystem, greaterThanOrEqualTo(1.5));
    },
  );

  testWidgets('Welcome and Log in read in French with larger text', (
    tester,
  ) async {
    usePhoneSize(tester);
    await sessionCubit.restore();
    final router = buildRouter();
    addTearDown(router.dispose);
    final frenchComfort = ComfortCubit(
      InMemoryComfortStorage(
        const ComfortState(language: AppLanguage.french, largerText: true),
      ),
    );
    addTearDown(frenchComfort.close);
    await frenchComfort.load();

    await tester.pumpWidget(
      AutoCareApp(
        router: router,
        sessionCubit: sessionCubit,
        comfortCubit: frenchComfort,
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Commencer'), findsOneWidget);
    expect(tester.takeException(), isNull);

    // The welcome page scrolls; with Larger text the link is below the fold.
    final logIn = find.textContaining('Se connecter', findRichText: true);
    await tester.ensureVisible(logIn);
    await tester.pumpAndSettle();
    await tester.tap(logIn);
    await tester.pumpAndSettle();
    expect(find.text('Bon retour'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
