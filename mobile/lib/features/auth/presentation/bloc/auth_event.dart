import 'package:equatable/equatable.dart';

sealed class AuthEvent extends Equatable {
  const AuthEvent();

  @override
  List<Object?> get props => [];
}

class AuthLoginSubmitted extends AuthEvent {
  const AuthLoginSubmitted({
    required this.login,
    required this.password,
    this.restoreAccount = false,
  });

  final String login;
  final String password;
  final bool restoreAccount;

  @override
  List<Object?> get props => [login, password, restoreAccount];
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

class AuthErrorCleared extends AuthEvent {
  const AuthErrorCleared();
}
