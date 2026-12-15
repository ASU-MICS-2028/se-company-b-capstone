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
    bool restoreAccount = false,
  });

  Future<Result<UserEntity>> getCurrentUser();

  Future<Result<void>> deleteAccount({
    required String password,
    required bool allowRestore,
  });
}
