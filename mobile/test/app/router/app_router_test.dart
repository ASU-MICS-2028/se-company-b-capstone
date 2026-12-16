import 'package:autocare_mobile/app/app.dart';
import 'package:autocare_mobile/app/router/app_router.dart';
import 'package:autocare_mobile/app/router/app_shell.dart';
import 'package:autocare_mobile/core/result/result.dart';
import 'package:autocare_mobile/core/session/session_cubit.dart';
import 'package:autocare_mobile/core/storage/token_storage.dart';
import 'package:autocare_mobile/features/auth/domain/entities/user_entity.dart';
import 'package:autocare_mobile/features/auth/domain/repositories/auth_repository.dart';
import 'package:autocare_mobile/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:autocare_mobile/features/auth/presentation/cubit/account_cubit.dart';
import 'package:autocare_mobile/features/mechanic_app/domain/repositories/job_requests_repository.dart';
import 'package:autocare_mobile/features/mechanic_app/domain/repositories/my_listing_repository.dart';
import 'package:autocare_mobile/features/mechanic_app/presentation/cubit/my_listing_cubit.dart';
import 'package:autocare_mobile/features/mechanic_app/presentation/cubit/requests_cubit.dart';
import 'package:autocare_mobile/features/mechanic_app/presentation/pages/my_listing_page.dart';
import 'package:autocare_mobile/features/mechanic_app/presentation/pages/requests_page.dart';
import 'package:autocare_mobile/features/mechanics/domain/usecases/get_mechanic_profile.dart';
import 'package:autocare_mobile/features/mechanics/domain/usecases/get_search_options.dart';
import 'package:autocare_mobile/features/mechanics/presentation/cubit/find_mechanic_cubit.dart';
import 'package:autocare_mobile/features/mechanics/presentation/cubit/mechanic_profile_cubit.dart';
import 'package:autocare_mobile/features/vehicles/domain/repositories/vehicles_repository.dart';
import 'package:autocare_mobile/features/vehicles/presentation/bloc/add_vehicle_bloc.dart';
import 'package:autocare_mobile/features/vehicles/presentation/cubit/garage_cubit.dart';
import 'package:autocare_mobile/features/vehicles/presentation/cubit/vehicle_detail_cubit.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:mocktail/mocktail.dart';

import '../../features/mechanic_app/fixtures.dart';
import '../../features/mechanics/fixtures.dart';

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

class _MockJobRequestsRepository extends Mock
    implements JobRequestsRepository {}

class _MockMyListingRepository extends Mock implements MyListingRepository {}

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

  group('log-in routing by role (#194)', () {
    late _MockMyListingRepository listingRepository;
    late _MockJobRequestsRepository requestsRepository;

    setUp(() {
      listingRepository = _MockMyListingRepository();
      requestsRepository = _MockJobRequestsRepository();
      when(
        () => requestsRepository.getRequests(),
      ).thenAnswer((_) async => Success([jobRequest()]));
      when(
        () => listingRepository.getListing(),
      ).thenAnswer((_) async => Success(listing()));
    });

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
        myListingCubitFactory: () => MyListingCubit(listingRepository),
        requestsCubitFactory: () => RequestsCubit(requestsRepository),
      );
      addTearDown(router.dispose);
      return router;
    }

    testWidgets('a mechanic lands on My listing, not the Garage', (
      tester,
    ) async {
      await sessionCubit.signedIn(tokenFor('mechanic'));
      final router = createRouter();

      await tester.pumpWidget(
        AutoCareApp(router: router, sessionCubit: sessionCubit),
      );
      await tester.pumpAndSettle();

      expect(find.byType(MyListingPage), findsOneWidget);
      expect(find.byType(AppShell), findsNothing);
      expect(find.byType(MechanicShell), findsOneWidget);

      router.go(AppRoutes.mechanics);
      await tester.pumpAndSettle();
      expect(find.byType(MyListingPage), findsOneWidget);

      await tester.tap(find.byTooltip('Log out'));
      await tester.pumpAndSettle();
      expect(find.text('Get started'), findsOneWidget);
    });

    testWidgets('a mechanic switches between Requests and My listing', (
      tester,
    ) async {
      await sessionCubit.signedIn(tokenFor('mechanic'));
      final router = createRouter();
      await tester.pumpWidget(
        AutoCareApp(router: router, sessionCubit: sessionCubit),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Requests'));
      await tester.pumpAndSettle();
      expect(find.byType(RequestsPage), findsOneWidget);
      expect(find.text("Car won't start"), findsOneWidget);

      await tester.tap(find.text('My listing'));
      await tester.pumpAndSettle();
      expect(find.byType(MyListingPage), findsOneWidget);
    });

    testWidgets('a driver who opens a mechanic link goes to the Garage', (
      tester,
    ) async {
      await sessionCubit.signedIn(tokenFor('driver'));
      final router = createRouter(initialLocation: AppRoutes.myListing);

      await tester.pumpWidget(
        AutoCareApp(router: router, sessionCubit: sessionCubit),
      );
      await tester.pumpAndSettle();

      expect(find.byType(MyListingPage), findsNothing);
      expect(find.byType(AppShell), findsOneWidget);
      verifyNever(() => listingRepository.getListing());
    });
  });
}
