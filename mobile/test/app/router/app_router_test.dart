import 'package:autocare_mobile/app/app.dart';
import 'package:autocare_mobile/app/router/app_router.dart';
import 'package:autocare_mobile/app/router/app_shell.dart';
import 'package:autocare_mobile/core/result/result.dart';
import 'package:autocare_mobile/core/session/session_cubit.dart';
import 'package:autocare_mobile/core/storage/token_storage.dart';
import 'package:autocare_mobile/features/health/domain/entities/health_entity.dart';
import 'package:autocare_mobile/features/health/domain/usecases/get_health_status.dart';
import 'package:autocare_mobile/features/health/presentation/bloc/health_bloc.dart';
import 'package:autocare_mobile/features/mechanics/domain/usecases/get_mechanic_profile.dart';
import 'package:autocare_mobile/features/mechanics/domain/usecases/get_search_options.dart';
import 'package:autocare_mobile/features/mechanics/presentation/cubit/find_mechanic_cubit.dart';
import 'package:autocare_mobile/features/mechanics/presentation/cubit/mechanic_profile_cubit.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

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

class _MockGetHealthStatus extends Mock implements GetHealthStatus {}

class _MockGetSearchOptions extends Mock implements GetSearchOptions {}

class _MockGetMechanicProfile extends Mock implements GetMechanicProfile {}

void main() {
  late _InMemoryTokenStorage storage;
  late SessionCubit sessionCubit;
  late _MockGetHealthStatus getHealthStatus;
  late _MockGetSearchOptions getSearchOptions;

  setUp(() {
    storage = _InMemoryTokenStorage();
    sessionCubit = SessionCubit(storage);
    getHealthStatus = _MockGetHealthStatus();
    getSearchOptions = _MockGetSearchOptions();
    when(() => getSearchOptions()).thenAnswer(
      (_) async =>
          const Success(SearchOptions(services: [], neighbourhoods: [])),
    );
    when(() => getHealthStatus()).thenAnswer(
      (_) async =>
          const Success(HealthEntity(status: 'ok', version: '0.1.0', db: 'ok')),
    );
  });

  tearDown(() async {
    await sessionCubit.close();
  });

  testWidgets('bottom navigation switches between Garage, Mechanics, Account', (
    tester,
  ) async {
    await sessionCubit.restore();
    final router = AppRouter.create(
      sessionCubit: sessionCubit,
      healthBlocFactory: () => HealthBloc(getHealthStatus: getHealthStatus),
      findMechanicCubitFactory: () =>
          FindMechanicCubit(getSearchOptions: getSearchOptions),
    );
    addTearDown(router.dispose);

    await tester.pumpWidget(
      AutoCareApp(router: router, sessionCubit: sessionCubit),
    );
    await tester.pumpAndSettle();

    expect(find.byType(AppShell), findsOneWidget);
    expect(find.text('API: ok · DB: ok · v0.1.0'), findsOneWidget);

    await tester.tap(find.text('Mechanics'));
    await tester.pumpAndSettle();
    expect(find.text('Find a mechanic'), findsOneWidget);

    await tester.tap(find.text('Account'));
    await tester.pumpAndSettle();
    expect(
      find.text(
        'Driver profile, comfort settings, and sign out will appear here.',
      ),
      findsOneWidget,
    );
  });

  testWidgets(
    'requireAuth redirects unauthenticated users to /auth and back on sign-in',
    (tester) async {
      await sessionCubit.restore();
      final router = AppRouter.create(
        sessionCubit: sessionCubit,
        requireAuth: true,
        healthBlocFactory: () => HealthBloc(getHealthStatus: getHealthStatus),
      );
      addTearDown(router.dispose);

      await tester.pumpWidget(
        AutoCareApp(router: router, sessionCubit: sessionCubit),
      );
      await tester.pumpAndSettle();

      expect(find.text('Sign in'), findsWidgets);
      expect(find.byType(AppShell), findsNothing);

      await sessionCubit.signedIn('valid-token');
      await tester.pumpAndSettle();

      expect(find.byType(AppShell), findsOneWidget);
      expect(find.text('API: ok · DB: ok · v0.1.0'), findsOneWidget);

      await sessionCubit.signedOut();
      await tester.pumpAndSettle();

      expect(find.text('Sign in'), findsWidgets);
    },
  );

  testWidgets('a saved profile link opens F7; Back goes to Find a mechanic', (
    tester,
  ) async {
    final getProfile = _MockGetMechanicProfile();
    when(() => getProfile('M01')).thenAnswer((_) async => Success(profile()));
    await sessionCubit.restore();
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
}
