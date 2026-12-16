import 'package:equatable/equatable.dart';

sealed class AuthEvent extends Equatable {
  const AuthEvent();

  @override
  List<Object?> get props => [];
}

class AuthLoginSubmitted extends AuthEvent {
  const AuthLoginSubmitted({required this.login, required this.password});

  final String login;
  final String password;

  @override
  List<Object?> get props => [login, password];
}

class AuthRegisterSubmitted extends AuthEvent {
  const AuthRegisterSubmitted({
    required this.fullName,
    this.email,
    this.phone,
    this.phoneCountry = 'GH',
    required this.password,
  });

  final String fullName;
  final String? email;
  final String? phone;
  final String phoneCountry;
  final String password;

  @override
  List<Object?> get props => [fullName, email, phone, phoneCountry, password];
}

/// M0 · The mechanic typed the code Nkenten texted them and a new password.
class AuthInviteAccepted extends AuthEvent {
  const AuthInviteAccepted({required this.code, required this.password});

  final String code;
  final String password;

  @override
  List<Object?> get props => [code, password];
}

class AuthErrorCleared extends AuthEvent {
  const AuthErrorCleared();
}
