import '../../../../core/error/exceptions.dart';
import '../../../../core/network/api_client.dart';
import '../models/auth_session_model.dart';
import '../models/user_model.dart';

abstract class AuthRemoteDataSource {
  Future<AuthSessionModel> register({
    required String fullName,
    String? email,
    String? phone,
    String phoneCountry = 'GH',
    required String password,
  });

  Future<AuthSessionModel> login({
    required String login,
    required String password,
  });

  Future<AuthSessionModel> acceptInvite({
    required String code,
    required String password,
  });

  Future<UserModel> getCurrentUser();

  Future<void> deleteAccount({required String password});
}

class AuthRemoteDataSourceImpl implements AuthRemoteDataSource {
  const AuthRemoteDataSourceImpl(this._apiClient);

  final ApiClient _apiClient;

  @override
  Future<AuthSessionModel> register({
    required String fullName,
    String? email,
    String? phone,
    String phoneCountry = 'GH',
    required String password,
  }) async {
    final body = <String, dynamic>{
      'full_name': fullName.trim(),
      'phone_country': phoneCountry,
      'password': password,
      if (email != null && email.trim().isNotEmpty) 'email': email.trim(),
      if (phone != null && phone.trim().isNotEmpty) 'phone': phone.trim(),
    };
    final decoded = await _apiClient.postJson(
      '/api/v1/auth/register',
      body: body,
    );
    return _parseSession(decoded);
  }

  @override
  Future<AuthSessionModel> login({
    required String login,
    required String password,
  }) async {
    final decoded = await _apiClient.postJson(
      '/api/v1/auth/login',
      body: {'login': login.trim(), 'password': password},
    );
    return _parseSession(decoded);
  }

  /// The server ignores case, spaces and dashes in [code], so it is sent as
  /// typed, trimmed.
  @override
  Future<AuthSessionModel> acceptInvite({
    required String code,
    required String password,
  }) async {
    final decoded = await _apiClient.postJson(
      '/api/v1/auth/invites/accept',
      body: {'code': code.trim(), 'password': password},
    );
    return _parseSession(decoded);
  }

  @override
  Future<UserModel> getCurrentUser() async {
    final json = await _apiClient.getJson(
      '/api/v1/auth/me',
      authenticated: true,
    );
    return UserModel.fromJson(json);
  }

  @override
  Future<void> deleteAccount({required String password}) => _apiClient.delete(
    '/api/v1/auth/me',
    authenticated: true,
    body: {'password': password, 'mode': 'immediate'},
  );

  AuthSessionModel _parseSession(dynamic decoded) {
    if (decoded is Map<String, dynamic>) {
      return AuthSessionModel.fromJson(decoded);
    }
    throw const ApiException(
      statusCode: 500,
      code: 'invalid_response',
      message: 'Unexpected response from server', // l10n-ignore
    );
  }
}
