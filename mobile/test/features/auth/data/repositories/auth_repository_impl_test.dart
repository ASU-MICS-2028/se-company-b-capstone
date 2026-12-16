import 'package:autocare_mobile/core/error/exceptions.dart';
import 'package:autocare_mobile/core/error/failures.dart';
import 'package:autocare_mobile/core/result/result.dart';
import 'package:autocare_mobile/features/auth/data/datasources/auth_remote_datasource.dart';
import 'package:autocare_mobile/features/auth/data/models/auth_session_model.dart';
import 'package:autocare_mobile/features/auth/data/models/user_model.dart';
import 'package:autocare_mobile/features/auth/data/repositories/auth_repository_impl.dart';
import 'package:autocare_mobile/features/auth/domain/entities/auth_session_entity.dart';
import 'package:autocare_mobile/features/auth/domain/entities/user_entity.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class _MockAuthRemoteDataSource extends Mock implements AuthRemoteDataSource {}

void main() {
  late _MockAuthRemoteDataSource remote;
  late AuthRepositoryImpl repository;

  const sampleUser = UserModel(
    id: 1,
    fullName: 'Ama Mensah',
    email: 'ama@example.com',
    phone: null,
    role: 'driver',
  );

  const sampleSession = AuthSessionModel(
    accessToken: 'jwt-token',
    expiresIn: 604800,
    user: sampleUser,
  );

  setUp(() {
    remote = _MockAuthRemoteDataSource();
    repository = AuthRepositoryImpl(remote);
  });

  test('register returns Success with AuthSessionEntity', () async {
    when(
      () => remote.register(
        fullName: 'Ama Mensah',
        email: 'ama@example.com',
        phone: null,
        phoneCountry: 'GH',
        password: 'password123',
      ),
    ).thenAnswer((_) async => sampleSession);

    final result = await repository.register(
      fullName: 'Ama Mensah',
      email: 'ama@example.com',
      password: 'password123',
    );

    expect(result, isA<Success<AuthSessionEntity>>());
    expect((result as Success<AuthSessionEntity>).value, sampleSession);
  });

  test(
    'register maps 409 account_exists to ValidationFailure with details',
    () async {
      when(
        () => remote.register(
          fullName: any(named: 'fullName'),
          email: any(named: 'email'),
          phone: any(named: 'phone'),
          phoneCountry: any(named: 'phoneCountry'),
          password: any(named: 'password'),
        ),
      ).thenThrow(
        const ApiException(
          statusCode: 409,
          code: 'account_exists',
          message: 'An account with this email exists',
          details: {'field': 'email'},
        ),
      );

      final result = await repository.register(
        fullName: 'Ama Mensah',
        email: 'ama@example.com',
        password: 'password123',
      );

      expect(result, isA<Err<AuthSessionEntity>>());
      expect(
        (result as Err<AuthSessionEntity>).failure,
        const ValidationFailure(
          'An account with this email exists',
          code: 'account_exists',
          details: {'field': 'email'},
        ),
      );
    },
  );

  test('login maps 401 invalid_credentials to AuthFailure', () async {
    when(
      () => remote.login(
        login: any(named: 'login'),
        password: any(named: 'password'),
      ),
    ).thenThrow(
      const ApiException(
        statusCode: 401,
        code: 'invalid_credentials',
        message: 'Incorrect email, phone number or password',
      ),
    );

    final result = await repository.login(
      login: 'ama@example.com',
      password: 'wrong',
    );

    expect(result, isA<Err<AuthSessionEntity>>());
    expect(
      (result as Err<AuthSessionEntity>).failure,
      const AuthFailure(
        'Incorrect email, phone number or password',
        code: 'invalid_credentials',
      ),
    );
  });

  group('acceptInvite (M0, D-015)', () {
    test('returns the new session', () async {
      when(
        () => remote.acceptInvite(code: 'K7QM-2XWD-9HNP', password: 'pw-12345'),
      ).thenAnswer((_) async => sampleSession);

      final result = await repository.acceptInvite(
        code: 'K7QM-2XWD-9HNP',
        password: 'pw-12345',
      );

      expect(result, isA<Success<AuthSessionEntity>>());
    });

    for (final (status, code) in [
      (404, 'not_found'),
      (410, 'invite_expired'),
    ]) {
      test('keeps the $code code from a $status', () async {
        when(
          () => remote.acceptInvite(
            code: any(named: 'code'),
            password: any(named: 'password'),
          ),
        ).thenThrow(ApiException(statusCode: status, code: code, message: 'x'));

        final result = await repository.acceptInvite(code: 'X', password: 'y');

        final failure = (result as Err<AuthSessionEntity>).failure;
        expect(failure, isA<ValidationFailure>());
        expect(failure.code, code);
      });
    }
  });

  test('getCurrentUser maps NetworkException to NetworkFailure', () async {
    when(
      () => remote.getCurrentUser(),
    ).thenThrow(const NetworkException('No connection'));

    final result = await repository.getCurrentUser();

    expect(result, isA<Err<UserEntity>>());
    expect(
      (result as Err<UserEntity>).failure,
      const NetworkFailure('No connection'),
    );
  });
}
