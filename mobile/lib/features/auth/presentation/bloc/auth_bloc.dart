import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/error/failures.dart';
import '../../../../core/result/result.dart';
import '../../../../core/session/session_cubit.dart';
import '../../domain/repositories/auth_repository.dart';
import 'auth_event.dart';
import 'auth_state.dart';

class AuthBloc extends Bloc<AuthEvent, AuthState> {
  AuthBloc({
    required AuthRepository authRepository,
    required SessionCubit sessionCubit,
  }) : _authRepository = authRepository,
       _sessionCubit = sessionCubit,
       super(const AuthInitial()) {
    on<AuthLoginSubmitted>(_onLoginSubmitted);
    on<AuthRegisterSubmitted>(_onRegisterSubmitted);
    on<AuthInviteAccepted>(_onInviteAccepted);
    on<AuthErrorCleared>((_, emit) => emit(const AuthInitial()));
  }

  final AuthRepository _authRepository;
  final SessionCubit _sessionCubit;

  Future<void> _onLoginSubmitted(
    AuthLoginSubmitted event,
    Emitter<AuthState> emit,
  ) async {
    emit(const AuthSubmitting());
    final result = await _authRepository.login(
      login: event.login,
      password: event.password,
    );
    switch (result) {
      case Success(:final value):
        await _sessionCubit.signedIn(
          value.accessToken,
          refreshToken: value.refreshToken,
          verified: value.user.verified,
          firstName: value.user.firstName,
        );
        emit(AuthSuccess(user: value.user, isNewAccount: false));
      case Err(:final failure):
        emit(_toFailureState(failure));
    }
  }

  Future<void> _onRegisterSubmitted(
    AuthRegisterSubmitted event,
    Emitter<AuthState> emit,
  ) async {
    emit(const AuthSubmitting());
    final result = await _authRepository.register(
      fullName: event.fullName,
      email: event.email,
      phone: event.phone,
      phoneCountry: event.phoneCountry,
      password: event.password,
    );
    switch (result) {
      case Success(:final value):
        await _sessionCubit.signedIn(
          value.accessToken,
          refreshToken: value.refreshToken,
          verified: value.user.verified,
          justRegistered: true,
          firstName: value.user.firstName,
        );
        emit(AuthSuccess(user: value.user, isNewAccount: true));
      case Err(:final failure):
        emit(_toFailureState(failure));
    }
  }

  Future<void> _onInviteAccepted(
    AuthInviteAccepted event,
    Emitter<AuthState> emit,
  ) async {
    emit(const AuthSubmitting());
    final result = await _authRepository.acceptInvite(
      code: event.code,
      password: event.password,
    );
    switch (result) {
      case Success(:final value):
        // The token says `mechanic`, so the router sends them to My listing.
        await _sessionCubit.signedIn(
          value.accessToken,
          firstName: value.user.firstName,
        );
        emit(AuthSuccess(user: value.user, isNewAccount: true));
      case Err(:final failure):
        emit(_toFailureState(failure));
    }
  }

  AuthFailureState _toFailureState(Failure failure) {
    String? field;
    if (failure is ValidationFailure && failure.details is Map) {
      final map = failure.details! as Map;
      if (map['field'] is String) {
        field = map['field'] as String;
      }
    }
    return AuthFailureState(
      message: failure.message,
      code: failure.code,
      field: field,
      source: failure,
    );
  }
}
