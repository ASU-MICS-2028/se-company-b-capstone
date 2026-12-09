import 'package:equatable/equatable.dart';

enum SessionStatus { unknown, authenticated, unauthenticated }

class SessionState extends Equatable {
  const SessionState._(
    this.status, {
    this.token,
    this.justRegistered = false,
    this.firstName,
  });

  const SessionState.unknown() : this._(SessionStatus.unknown);

  const SessionState.authenticated(
    String token, {
    bool justRegistered = false,
    String? firstName,
  }) : this._(
         SessionStatus.authenticated,
         token: token,
         justRegistered: justRegistered,
         firstName: firstName,
       );

  const SessionState.unauthenticated() : this._(SessionStatus.unauthenticated);

  final SessionStatus status;
  final String? token;

  /// True immediately after a new driver registers until they dismiss A7.
  final bool justRegistered;

  /// First name shown on A7 ("You're in, Ama") right after sign-up.
  final String? firstName;

  bool get isAuthenticated => status == SessionStatus.authenticated;

  @override
  List<Object?> get props => [status, token, justRegistered, firstName];
}
