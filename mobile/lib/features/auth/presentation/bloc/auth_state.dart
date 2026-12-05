import 'package:equatable/equatable.dart';

import '../../domain/entities/user_entity.dart';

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
  const AuthSuccess({
    required this.user,
    required this.isNewAccount,
  });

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
  });

  final String message;
  final String? code;
  final String? field;

  bool get isAccountExists => code == 'account_exists';

  @override
  List<Object?> get props => [message, code, field];
}
