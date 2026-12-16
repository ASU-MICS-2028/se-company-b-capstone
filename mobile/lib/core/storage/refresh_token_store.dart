import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Keeps the refresh token from log-in, sign-up or `/auth/refresh` (contract: Stay signed
/// in). Separate from [TokenStorage] so the access token's storage stays unchanged.
class RefreshTokenStore {
  RefreshTokenStore({FlutterSecureStorage? storage})
    : _storage = storage ?? const FlutterSecureStorage();

  static const _key = 'autocare_refresh_token';
  final FlutterSecureStorage _storage;

  Future<String?> read() => _storage.read(key: _key);

  Future<void> save(String token) => _storage.write(key: _key, value: token);

  Future<void> clear() => _storage.delete(key: _key);
}
