import 'package:equatable/equatable.dart';

import '../../domain/entities/user_entity.dart';
import '../../../../core/error/failures.dart';

sealed class AuthState extends Equatable {
  const AuthState();

  @override
  List<Object?> get props => [];
}

class AuthInitial extends AuthState {
  const AuthInitial();
}

class AuthSubmitting extends AuthState {
  const AuthSubmitting();
}

class AuthSuccess extends AuthState {
  const AuthSuccess({required this.user, required this.isNewAccount});

  final UserEntity user;
  final bool isNewAccount;

  @override
  List<Object?> get props => [user, isNewAccount];
}

class AuthFailureState extends AuthState {
  const AuthFailureState({
    required this.message,
    this.code,
    this.field,
    this.source,
  });

  final String message;
  final String? code;
  final String? field;

  /// The original failure, kept so its type (e.g. [NetworkFailure]) still
  /// picks the right translation. Not part of equality.
  final Failure? source;

  bool get isAccountExists => code == 'account_exists';

  /// The failure behind this state, for [failureMessage].
  Failure get failure =>
      source ??
      ValidationFailure(
        message,
        code: code,
        details: field == null ? null : {'field': field},
      );

  @override
  List<Object?> get props => [message, code, field];
}
