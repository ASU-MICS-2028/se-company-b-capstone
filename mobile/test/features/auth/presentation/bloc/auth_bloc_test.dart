import 'package:autocare_mobile/core/error/failures.dart';
import 'package:autocare_mobile/core/result/result.dart';
import 'package:autocare_mobile/core/session/session_cubit.dart';
import 'package:autocare_mobile/core/storage/token_storage.dart';
import 'package:autocare_mobile/features/auth/domain/entities/auth_session_entity.dart';
import 'package:autocare_mobile/features/auth/domain/entities/user_entity.dart';
import 'package:autocare_mobile/features/auth/domain/repositories/auth_repository.dart';
import 'package:autocare_mobile/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:autocare_mobile/features/auth/presentation/bloc/auth_event.dart';
import 'package:autocare_mobile/features/auth/presentation/bloc/auth_state.dart';
import 'package:autocare_mobile/l10n/failure_messages.dart';
import 'package:autocare_mobile/l10n/l10n.dart';
import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class _MockAuthRepository extends Mock implements AuthRepository {}

class _InMemoryTokenStorage implements TokenStorage {
  String? token;

  @override
  Future<void> clearToken() async => token = null;

  @override
  Future<String?> readToken() async => token;

  @override
  Future<void> saveToken(String value) async => token = value;
}

void main() {
  late _MockAuthRepository repository;
  late _InMemoryTokenStorage tokenStorage;
  late SessionCubit sessionCubit;

  const user = UserEntity(
    id: 1,
    fullName: 'Ama Mensah',
    email: 'ama@example.com',
    role: 'driver',
  );

  const session = AuthSessionEntity(
    accessToken: 'jwt-123',
    expiresIn: 604800,
    user: user,
  );

  setUp(() {
    repository = _MockAuthRepository();
    tokenStorage = _InMemoryTokenStorage();
    sessionCubit = SessionCubit(tokenStorage);
  });

  tearDown(() async {
    await sessionCubit.close();
  });

  blocTest<AuthBloc, AuthState>(
    'AuthLoginSubmitted signs in session and emits AuthSuccess',
    build: () {
      when(
        () =>
            repository.login(login: 'ama@example.com', password: 'password123'),
      ).thenAnswer((_) async => const Success(session));
      return AuthBloc(authRepository: repository, sessionCubit: sessionCubit);
    },
    act: (bloc) => bloc.add(
      const AuthLoginSubmitted(
        login: 'ama@example.com',
        password: 'password123',
      ),
    ),
    expect: () => const [
      AuthSubmitting(),
      AuthSuccess(user: user, isNewAccount: false),
    ],
    verify: (_) {
      expect(tokenStorage.token, 'jwt-123');
      expect(sessionCubit.state.isAuthenticated, isTrue);
      expect(sessionCubit.state.justRegistered, isFalse);
    },
  );

  blocTest<AuthBloc, AuthState>(
    'AuthInviteAccepted signs the new mechanic in (M0, D-015)',
    build: () {
      when(
        () => repository.acceptInvite(
          code: 'K7QM-2XWD-9HNP',
          password: 'Kojo-pass-2026',
        ),
      ).thenAnswer((_) async => const Success(session));
      return AuthBloc(authRepository: repository, sessionCubit: sessionCubit);
    },
    act: (bloc) => bloc.add(
      const AuthInviteAccepted(
        code: 'K7QM-2XWD-9HNP',
        password: 'Kojo-pass-2026',
      ),
    ),
    expect: () => const [
      AuthSubmitting(),
      AuthSuccess(user: user, isNewAccount: true),
    ],
    verify: (_) => expect(tokenStorage.token, 'jwt-123'),
  );

  blocTest<AuthBloc, AuthState>(
    'AuthLoginSubmitted emits AuthFailureState on invalid credentials',
    build: () {
      when(
        () => repository.login(
          login: any(named: 'login'),
          password: any(named: 'password'),
        ),
      ).thenAnswer(
        (_) async => const Err(
          AuthFailure(
            'Incorrect email, phone number or password',
            code: 'invalid_credentials',
          ),
        ),
      );
      return AuthBloc(authRepository: repository, sessionCubit: sessionCubit);
    },
    act: (bloc) => bloc.add(
      const AuthLoginSubmitted(login: 'ama@example.com', password: 'wrong'),
    ),
    expect: () => const [
      AuthSubmitting(),
      AuthFailureState(
        message: 'Incorrect email, phone number or password',
        code: 'invalid_credentials',
      ),
    ],
    verify: (_) {
      expect(sessionCubit.state.isAuthenticated, isFalse);
    },
  );

  blocTest<AuthBloc, AuthState>(
    'AuthRegisterSubmitted marks justRegistered on SessionCubit and emits AuthSuccess',
    build: () {
      when(
        () => repository.register(
          fullName: 'Ama Mensah',
          email: 'ama@example.com',
          phone: null,
          phoneCountry: 'GH',
          password: 'password123',
        ),
      ).thenAnswer((_) async => const Success(session));
      return AuthBloc(authRepository: repository, sessionCubit: sessionCubit);
    },
    act: (bloc) => bloc.add(
      const AuthRegisterSubmitted(
        fullName: 'Ama Mensah',
        email: 'ama@example.com',
        password: 'password123',
      ),
    ),
    expect: () => const [
      AuthSubmitting(),
      AuthSuccess(user: user, isNewAccount: true),
    ],
    verify: (_) {
      expect(tokenStorage.token, 'jwt-123');
      expect(sessionCubit.state.isAuthenticated, isTrue);
      expect(sessionCubit.state.justRegistered, isTrue);
      expect(sessionCubit.state.firstName, 'Ama');
    },
  );

  blocTest<AuthBloc, AuthState>(
    'AuthRegisterSubmitted surfaces 409 account_exists field and exact message',
    build: () {
      when(
        () => repository.register(
          fullName: any(named: 'fullName'),
          email: any(named: 'email'),
          phone: any(named: 'phone'),
          phoneCountry: any(named: 'phoneCountry'),
          password: any(named: 'password'),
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
      return AuthBloc(authRepository: repository, sessionCubit: sessionCubit);
    },
    act: (bloc) => bloc.add(
      const AuthRegisterSubmitted(
        fullName: 'Ama Mensah',
        phone: '020 000 0001',
        phoneCountry: 'GH',
        password: 'password123',
      ),
    ),
    expect: () => const [
      AuthSubmitting(),
      AuthFailureState(
        message: 'An account with this phone number exists',
        code: 'account_exists',
        field: 'phone',
      ),
    ],
  );

  blocTest<AuthBloc, AuthState>(
    'keeps a network failure so French shows the network message',
    build: () {
      when(
        () => repository.login(login: 'ama@example.com', password: 'pw123456'),
      ).thenAnswer((_) async => const Err(NetworkFailure()));
      return AuthBloc(authRepository: repository, sessionCubit: sessionCubit);
    },
    act: (bloc) => bloc.add(
      const AuthLoginSubmitted(login: 'ama@example.com', password: 'pw123456'),
    ),
    verify: (bloc) {
      final state = bloc.state as AuthFailureState;
      expect(state.failure, isA<NetworkFailure>());
      expect(
        failureMessage(
          lookupAppLocalizations(const Locale('fr')),
          state.failure,
        ),
        'Impossible de joindre le serveur',
      );
    },
  );
}
