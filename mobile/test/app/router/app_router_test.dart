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
import 'package:autocare_mobile/features/health/domain/entities/health_entity.dart';
import 'package:autocare_mobile/features/health/domain/usecases/get_health_status.dart';
import 'package:autocare_mobile/features/health/presentation/bloc/health_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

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

class _MockAuthRepository extends Mock implements AuthRepository {}

void main() {
  late _InMemoryTokenStorage storage;
  late SessionCubit sessionCubit;
  late _MockGetHealthStatus getHealthStatus;
  late _MockAuthRepository authRepository;

  setUp(() {
    storage = _InMemoryTokenStorage();
    sessionCubit = SessionCubit(storage);
    getHealthStatus = _MockGetHealthStatus();
    authRepository = _MockAuthRepository();

    when(() => getHealthStatus()).thenAnswer(
      (_) async => const Success(
        HealthEntity(status: 'ok', version: '0.1.0', db: 'ok'),
      ),
    );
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

  testWidgets('bottom navigation switches between Garage, Mechanics, Account',
      (tester) async {
    await sessionCubit.signedIn('valid-token');
    final router = AppRouter.create(
      sessionCubit: sessionCubit,
      healthBlocFactory: () => HealthBloc(getHealthStatus: getHealthStatus),
      authBlocFactory: () => AuthBloc(
        authRepository: authRepository,
        sessionCubit: sessionCubit,
      ),
      accountCubitFactory: () => AccountCubit(
        authRepository: authRepository,
        sessionCubit: sessionCubit,
      ),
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
    expect(
      find.text('Assessed mechanic search (US-08 to US-11) will appear here.'),
      findsOneWidget,
    );

    await tester.tap(find.text('Account'));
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
        healthBlocFactory: () => HealthBloc(getHealthStatus: getHealthStatus),
        authBlocFactory: () => AuthBloc(
          authRepository: authRepository,
          sessionCubit: sessionCubit,
        ),
        accountCubitFactory: () => AccountCubit(
          authRepository: authRepository,
          sessionCubit: sessionCubit,
        ),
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
      expect(find.text('API: ok · DB: ok · v0.1.0'), findsOneWidget);

      await sessionCubit.signedOut();
      await tester.pumpAndSettle();

      expect(find.text('Get started'), findsOneWidget);
    },
  );
}
