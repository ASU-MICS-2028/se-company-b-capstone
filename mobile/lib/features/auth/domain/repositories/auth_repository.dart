import '../../../../core/result/result.dart';
import '../entities/auth_session_entity.dart';
import '../entities/user_entity.dart';

abstract class AuthRepository {
  Future<Result<AuthSessionEntity>> register({
    required String fullName,
    String? email,
    String? phone,
    String phoneCountry = 'GH',
    required String password,
  });

  Future<Result<AuthSessionEntity>> login({
    required String login,
    required String password,
  });

  /// M0 · Sets a mechanic's password from the code Nkenten texted them
  /// (D-015) and logs them in.
  Future<Result<AuthSessionEntity>> acceptInvite({
    required String code,
    required String password,
  });

  Future<Result<UserEntity>> getCurrentUser();

  Future<Result<void>> deleteAccount({required String password});
}
