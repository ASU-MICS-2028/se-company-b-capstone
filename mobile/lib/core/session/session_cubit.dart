import 'package:flutter_bloc/flutter_bloc.dart';

import '../storage/token_storage.dart';
import 'session_state.dart';

/// App-wide auth session cubit (ADR-006).
///
/// Drives `GoRouter` auth redirects and clears stored credentials on sign-out or 401.
class SessionCubit extends Cubit<SessionState> {
  SessionCubit(this._tokenStorage) : super(const SessionState.unknown());

  final TokenStorage _tokenStorage;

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
    bool justRegistered = false,
    String? firstName,
  }) async {
    await _tokenStorage.saveToken(token);
    emit(
      SessionState.authenticated(
        token,
        justRegistered: justRegistered,
        firstName: firstName,
      ),
    );
  }

  /// Clears the one-time post-registration flag after the driver taps Continue on A7.
  void acknowledgeAccountCreated() {
    final token = state.token;
    if (state.isAuthenticated && token != null && state.justRegistered) {
      emit(SessionState.authenticated(token));
    }
  }

  Future<void> signedOut() async {
    await _tokenStorage.clearToken();
    emit(const SessionState.unauthenticated());
  }
}
