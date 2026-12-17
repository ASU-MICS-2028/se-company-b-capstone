import 'package:autocare_mobile/app/app.dart';
import 'package:autocare_mobile/app/router/app_router.dart';
import 'package:autocare_mobile/app/router/app_shell.dart';
import 'package:autocare_mobile/core/result/result.dart';
import 'package:autocare_mobile/core/session/session_cubit.dart';
import 'package:autocare_mobile/core/storage/token_storage.dart';
import 'package:autocare_mobile/features/assistant/presentation/widgets/autocare_mascot_fab.dart';
import 'package:autocare_mobile/features/auth/domain/entities/user_entity.dart';
import 'package:autocare_mobile/features/auth/domain/repositories/auth_repository.dart';
import 'package:autocare_mobile/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:autocare_mobile/features/auth/presentation/cubit/account_cubit.dart';
import 'package:autocare_mobile/features/auth/presentation/pages/wrong_app_page.dart';
import 'package:autocare_mobile/features/mechanics/domain/usecases/get_mechanic_profile.dart';
import 'package:autocare_mobile/features/mechanics/domain/entities/service_request.dart';
import 'package:autocare_mobile/features/mechanics/domain/usecases/get_search_options.dart';
import 'package:autocare_mobile/features/mechanics/domain/usecases/request_service.dart';
import 'package:autocare_mobile/features/mechanics/presentation/cubit/find_mechanic_cubit.dart';
import 'package:autocare_mobile/features/mechanics/presentation/cubit/mechanic_profile_cubit.dart';
import 'package:autocare_mobile/features/mechanics/presentation/cubit/request_service_cubit.dart';
import 'package:autocare_mobile/features/mechanics/domain/repositories/mechanics_repository.dart';
import 'package:autocare_mobile/features/mechanics/presentation/cubit/my_requests_cubit.dart';
import 'package:autocare_mobile/features/vehicles/domain/repositories/vehicles_repository.dart';
import 'package:autocare_mobile/features/vehicles/presentation/bloc/add_vehicle_bloc.dart';
import 'package:autocare_mobile/features/vehicles/presentation/cubit/garage_cubit.dart';
import 'package:autocare_mobile/features/vehicles/presentation/cubit/vehicle_detail_cubit.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:mocktail/mocktail.dart';

import '../../helpers/tokens.dart';
import '../../features/mechanics/fixtures.dart';
import '../../helpers/a11y.dart';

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

class _MockVehiclesRepository extends Mock implements VehiclesRepository {}

class _MockGetSearchOptions extends Mock implements GetSearchOptions {}

class _MockGetMechanicProfile extends Mock implements GetMechanicProfile {}

class _MockRequestService extends Mock implements RequestService {}

class _MockMechanicsRepository extends Mock implements MechanicsRepository {}

void main() {
  late _InMemoryTokenStorage storage;
  late SessionCubit sessionCubit;
  late _MockAuthRepository authRepository;
  late _MockVehiclesRepository vehiclesRepository;
  late _MockGetSearchOptions getSearchOptions;

  setUp(() {
    storage = _InMemoryTokenStorage();
    sessionCubit = SessionCubit(storage);
    authRepository = _MockAuthRepository();
    vehiclesRepository = _MockVehiclesRepository();
    getSearchOptions = _MockGetSearchOptions();
    when(() => getSearchOptions()).thenAnswer(
      (_) async =>
          const Success(SearchOptions(services: [], neighbourhoods: [])),
    );

    when(
      () => vehiclesRepository.listVehicles(),
    ).thenAnswer((_) async => const Success([]));
    when(() => authRepository.getCurrentUser()).thenAnswer(
      (_) async => const Success(
        UserEntity(
          id: 1,
          fullName: 'Ama Mensah',
          email: 'ama@example.com',
          role: 'driver',
        ),
      ),
    );
  });

  tearDown(() async {
    await sessionCubit.close();
  });

  testWidgets('bottom navigation switches between Garage, Mechanics, Account', (
    tester,
  ) async {
    await sessionCubit.signedIn('valid-token');
    final router = AppRouter.create(
      sessionCubit: sessionCubit,
      authBlocFactory: () =>
          AuthBloc(authRepository: authRepository, sessionCubit: sessionCubit),
      accountCubitFactory: () => AccountCubit(
        authRepository: authRepository,
        sessionCubit: sessionCubit,
      ),
      garageCubitFactory: () => GarageCubit(vehiclesRepository),
      vehicleDetailCubitFactory: () => VehicleDetailCubit(vehiclesRepository),
      addVehicleBlocFactory: () => AddVehicleBloc(vehiclesRepository),
      findMechanicCubitFactory: () =>
          FindMechanicCubit(getSearchOptions: getSearchOptions),
    );
    addTearDown(router.dispose);

    await tester.pumpWidget(
      AutoCareApp(router: router, sessionCubit: sessionCubit),
    );
    await tester.pumpAndSettle();

    expect(find.byType(AppShell), findsOneWidget);
    expect(find.text('Add your first car'), findsOneWidget);
    // Drivers get the assistant button on their tabs.
    expect(find.byType(AutoCareMascotFab), findsOneWidget);
    await expectAccessible(tester);

    // Icon-only tabs are read once, by their name (no extra tooltip text).
    final handle = tester.ensureSemantics();
    expect(
      tester.getSemantics(find.bySemanticsLabel('Mechanics')),
      matchesSemantics(
        label: 'Mechanics',
        isButton: true,
        hasSelectedState: true,
        hasTapAction: true,
      ),
    );
    handle.dispose();

    await tester.tap(find.byTooltip('Mechanics'));
    await tester.pumpAndSettle();
    expect(find.text('Find a mechanic'), findsOneWidget);

    await tester.tap(find.byTooltip('Account'));
    await tester.pumpAndSettle();
    expect(find.text('Ama Mensah'), findsOneWidget);
    expect(find.text('COMFORT'), findsOneWidget);
  });

  testWidgets(
    'requireAuth redirects unauthenticated users to /auth and back on sign-in',
    (tester) async {
      await sessionCubit.restore();
      final router = AppRouter.create(
        sessionCubit: sessionCubit,
        requireAuth: true,
        authBlocFactory: () => AuthBloc(
          authRepository: authRepository,
          sessionCubit: sessionCubit,
        ),
        accountCubitFactory: () => AccountCubit(
          authRepository: authRepository,
          sessionCubit: sessionCubit,
        ),
        garageCubitFactory: () => GarageCubit(vehiclesRepository),
        vehicleDetailCubitFactory: () => VehicleDetailCubit(vehiclesRepository),
        addVehicleBlocFactory: () => AddVehicleBloc(vehiclesRepository),
      );
      addTearDown(router.dispose);

      await tester.pumpWidget(
        AutoCareApp(router: router, sessionCubit: sessionCubit),
      );
      await tester.pumpAndSettle();

      expect(find.text('Get started'), findsOneWidget);
      expect(find.byType(AppShell), findsNothing);

      await sessionCubit.signedIn('valid-token');
      await tester.pumpAndSettle();

      expect(find.byType(AppShell), findsOneWidget);
      expect(find.text('Add your first car'), findsOneWidget);

      await sessionCubit.signedOut();
      await tester.pumpAndSettle();

      expect(find.text('Get started'), findsOneWidget);
    },
  );

  testWidgets('a saved profile link opens F7; Back goes to Find a mechanic', (
    tester,
  ) async {
    final getProfile = _MockGetMechanicProfile();
    when(() => getProfile('M01')).thenAnswer((_) async => Success(profile()));
    await sessionCubit.signedIn('valid-token');
    final router = AppRouter.create(
      sessionCubit: sessionCubit,
      initialLocation: AppRoutes.mechanicProfile('M01'),
      findMechanicCubitFactory: () =>
          FindMechanicCubit(getSearchOptions: getSearchOptions),
      mechanicProfileCubitFactory: (id) =>
          MechanicProfileCubit(getMechanicProfile: getProfile, mechanicId: id),
    );
    addTearDown(router.dispose);

    await tester.pumpWidget(
      AutoCareApp(router: router, sessionCubit: sessionCubit),
    );
    await tester.pumpAndSettle();

    expect(find.text('Kojo Auto Works'), findsOneWidget);
    await tester.tap(find.byTooltip('Back'));
    await tester.pumpAndSettle();
    expect(find.text('Find a mechanic'), findsOneWidget);
  });

  testWidgets('F7 with a search → F11 → F12 → Back to Mechanics (#216)', (
    tester,
  ) async {
    final getProfile = _MockGetMechanicProfile();
    final requestService = _MockRequestService();
    when(() => getProfile('M01')).thenAnswer((_) async => Success(profile()));
    const sent = ServiceRequest(
      mechanicId: 'M01',
      serviceId: 'brake_service',
      neighbourhood: 'Osu',
    );
    when(
      () => requestService(sent),
    ).thenAnswer((_) async => const Success(null));
    await sessionCubit.signedIn('valid-token');
    final router = AppRouter.create(
      sessionCubit: sessionCubit,
      initialLocation:
          '${AppRoutes.mechanicProfile('M01')}'
          '?service=brake_service&label=Brake%20service&neighbourhood=Osu',
      findMechanicCubitFactory: () =>
          FindMechanicCubit(getSearchOptions: getSearchOptions),
      mechanicProfileCubitFactory: (id) =>
          MechanicProfileCubit(getMechanicProfile: getProfile, mechanicId: id),
      requestServiceCubitFactory: () =>
          RequestServiceCubit(requestService: requestService),
    );
    addTearDown(router.dispose);

    await tester.pumpWidget(
      AutoCareApp(router: router, sessionCubit: sessionCubit),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Request service'));
    await tester.pumpAndSettle();
    expect(find.text('Request brake service?'), findsOneWidget);
    await tester.tap(find.text('Send request'));
    await tester.pumpAndSettle();

    verify(() => requestService(sent)).called(1);
    expect(find.text('Request sent'), findsOneWidget);
    await tester.drag(find.text('Request sent'), const Offset(0, -300));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Back to Mechanics'));
    await tester.pumpAndSettle();
    expect(find.text('Find a mechanic'), findsOneWidget);
  });

  testWidgets('F12 → View my requests', (tester) async {
    final repo = _MockMechanicsRepository();
    final getProfile = _MockGetMechanicProfile();
    when(() => getProfile('M01')).thenAnswer((_) async => Success(profile()));
    when(() => repo.getMyRequests()).thenAnswer((_) async => const Success([]));
    await sessionCubit.signedIn('valid-token');
    final router = AppRouter.create(
      sessionCubit: sessionCubit,
      initialLocation: AppRoutes.requestSent(
        'M01',
        name: 'DEMO - Kojo Auto Works',
        isDemo: true,
      ),
      findMechanicCubitFactory: () =>
          FindMechanicCubit(getSearchOptions: getSearchOptions),
      mechanicProfileCubitFactory: (id) =>
          MechanicProfileCubit(getMechanicProfile: getProfile, mechanicId: id),
      myRequestsCubitFactory: () => MyRequestsCubit(repo),
    );
    addTearDown(router.dispose);

    await tester.pumpWidget(
      AutoCareApp(router: router, sessionCubit: sessionCubit),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('View my requests'));
    await tester.pumpAndSettle();

    expect(router.state.matchedLocation, AppRoutes.myRequests);
    expect(find.text('No requests yet'), findsOneWidget);
    verify(() => repo.getMyRequests()).called(1);
  });

  group('log-in routing by role (#194)', () {
    GoRouter createRouter({String initialLocation = AppRoutes.garage}) {
      final router = AppRouter.create(
        sessionCubit: sessionCubit,
        initialLocation: initialLocation,
        authBlocFactory: () => AuthBloc(
          authRepository: authRepository,
          sessionCubit: sessionCubit,
        ),
        garageCubitFactory: () => GarageCubit(vehiclesRepository),
        findMechanicCubitFactory: () =>
            FindMechanicCubit(getSearchOptions: getSearchOptions),
      );
      addTearDown(router.dispose);
      return router;
    }

    testWidgets('a mechanic is pointed to the AutoCare Mechanic app', (
      tester,
    ) async {
      await sessionCubit.signedIn(tokenFor('mechanic'));
      final router = createRouter();

      await tester.pumpWidget(
        AutoCareApp(router: router, sessionCubit: sessionCubit),
      );
      await tester.pumpAndSettle();

      expect(find.byType(WrongAppPage), findsOneWidget);
      expect(find.text('This app is for drivers'), findsOneWidget);
      expect(find.byType(AppShell), findsNothing);

      router.go(AppRoutes.mechanics);
      await tester.pumpAndSettle();
      expect(find.byType(WrongAppPage), findsOneWidget);

      await tester.tap(find.text('Log out'));
      await tester.pumpAndSettle();
      expect(find.text('Get started'), findsOneWidget);
    });

    testWidgets('a driver never sees the mechanic-app page', (tester) async {
      await sessionCubit.signedIn(tokenFor('driver'));
      final router = createRouter(initialLocation: AppRoutes.mechanicApp);

      await tester.pumpWidget(
        AutoCareApp(router: router, sessionCubit: sessionCubit),
      );
      await tester.pumpAndSettle();

      expect(find.byType(WrongAppPage), findsNothing);
      expect(find.byType(AppShell), findsOneWidget);
    });
  });
}
