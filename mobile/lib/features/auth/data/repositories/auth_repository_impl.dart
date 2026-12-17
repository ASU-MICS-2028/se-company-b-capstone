import '../../../../core/error/exceptions.dart';
import '../../../../core/error/failures.dart';
import '../../../../core/result/result.dart';
import '../../domain/entities/auth_session_entity.dart';
import '../../domain/entities/user_entity.dart';
import '../../domain/repositories/auth_repository.dart';
import '../datasources/auth_remote_datasource.dart';

class AuthRepositoryImpl implements AuthRepository {
  const AuthRepositoryImpl(this._remote);

  final AuthRemoteDataSource _remote;

  @override
  Future<Result<AuthSessionEntity>> register({
    required String fullName,
    String? email,
    String? phone,
    String phoneCountry = 'GH',
    required String password,
  }) {
    return _guard(
      () => _remote.register(
        fullName: fullName,
        email: email,
        phone: phone,
        phoneCountry: phoneCountry,
        password: password,
      ),
    );
  }

  @override
  Future<Result<AuthSessionEntity>> login({
    required String login,
    required String password,
  }) {
    return _guard(() => _remote.login(login: login, password: password));
  }

  @override
  Future<Result<AuthSessionEntity>> acceptInvite({
    required String code,
    required String password,
  }) {
    return _guard(() => _remote.acceptInvite(code: code, password: password));
  }

  @override
  Future<Result<UserEntity>> getCurrentUser() {
    return _guard(_remote.getCurrentUser);
  }

  @override
  Future<Result<void>> deleteAccount({required String password}) =>
      _guard(() => _remote.deleteAccount(password: password));

  Future<Result<T>> _guard<T>(Future<T> Function() action) async {
    try {
      return Success(await action());
    } on NetworkException catch (e) {
      return Err(NetworkFailure(e.message));
    } on ApiException catch (e) {
      return Err(_mapApiException(e));
    }
  }

  Failure _mapApiException(ApiException e) {
    if (e.statusCode == 401) {
      return AuthFailure(e.message, code: e.code);
    }
    if (e.statusCode == 400 ||
        e.statusCode == 404 ||
        e.statusCode == 409 ||
        e.statusCode == 410 ||
        e.statusCode == 422) {
      return ValidationFailure(e.message, code: e.code, details: e.details);
    }
    return ServerFailure(e.message, code: e.code, statusCode: e.statusCode);
  }
}
