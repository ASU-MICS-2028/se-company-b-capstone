import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../storage/refresh_token_store.dart';
import '../storage/token_storage.dart';
import 'session_state.dart';

/// App-wide auth session cubit (ADR-006).
///
/// Drives `GoRouter` auth redirects and clears stored credentials on sign-out or 401.
class SessionCubit extends Cubit<SessionState> {
  SessionCubit(
    this._tokenStorage, {
    RefreshTokenStore? refreshStore,
    this.revoke,
  }) : _refreshStore = refreshStore,
       super(const SessionState.unknown());

  final TokenStorage _tokenStorage;
  final RefreshTokenStore? _refreshStore;

  /// Called with the refresh token on sign-out, to revoke it on the server.
  final Future<void> Function(String refreshToken)? revoke;

  Future<void> restore() async {
    final token = await _tokenStorage.readToken();
    if (token != null && token.isNotEmpty) {
      emit(SessionState.authenticated(token));
    } else {
      emit(const SessionState.unauthenticated());
    }
  }

  Future<void> signedIn(
    String token, {
    String? refreshToken,
    bool justRegistered = false,
    String? firstName,
    bool verified = true,
  }) async {
    await _tokenStorage.saveToken(token);
    if (refreshToken != null) await _refreshStore?.save(refreshToken);
    emit(
      SessionState.authenticated(
        token,
        justRegistered: justRegistered,
        firstName: firstName,
        needsVerification: !verified,
      ),
    );
  }

  /// The API answered 403 `verification_required` (e.g. the app was reopened mid sign-up).
  void verificationRequired() {
    final token = state.token;
    if (state.isAuthenticated && token != null && !state.needsVerification) {
      emit(
        SessionState.authenticated(
          token,
          justRegistered: state.justRegistered,
          firstName: state.firstName,
          needsVerification: true,
        ),
      );
    }
  }

  /// The sign-up code was accepted.
  void markVerified() {
    final token = state.token;
    if (state.isAuthenticated && token != null) {
      emit(
        SessionState.authenticated(
          token,
          justRegistered: state.justRegistered,
          firstName: state.firstName,
        ),
      );
    }
  }

  /// Clears the one-time post-registration flag after the driver taps Continue on A7.
  void acknowledgeAccountCreated() {
    final token = state.token;
    if (state.isAuthenticated && token != null && state.justRegistered) {
      emit(SessionState.authenticated(token));
    }
  }

  /// A refresh replaced both tokens; the user stays where they are.
  Future<void> tokensRefreshed(String token, String refreshToken) async {
    await _tokenStorage.saveToken(token);
    await _refreshStore?.save(refreshToken);
    emit(
      SessionState.authenticated(
        token,
        justRegistered: state.justRegistered,
        firstName: state.firstName,
        needsVerification: state.needsVerification,
      ),
    );
  }

  Future<void> signedOut() async {
    final refreshToken = await _refreshStore?.read();
    await _refreshStore?.clear();
    if (refreshToken != null) unawaited(revoke?.call(refreshToken));
    await _tokenStorage.clearToken();
    emit(const SessionState.unauthenticated());
  }
}
