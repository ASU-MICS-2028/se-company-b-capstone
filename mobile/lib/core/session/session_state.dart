import 'package:equatable/equatable.dart';

import 'token_claims.dart';

enum SessionStatus { unknown, authenticated, unauthenticated }

class SessionState extends Equatable {
  const SessionState._(
    this.status, {
    this.token,
    this.justRegistered = false,
    this.firstName,
    this.needsVerification = false,
  });

  const SessionState.unknown() : this._(SessionStatus.unknown);

  const SessionState.authenticated(
    String token, {
    bool justRegistered = false,
    String? firstName,
    bool needsVerification = false,
  }) : this._(
         SessionStatus.authenticated,
         token: token,
         justRegistered: justRegistered,
         firstName: firstName,
         needsVerification: needsVerification,
       );

  const SessionState.unauthenticated() : this._(SessionStatus.unauthenticated);

  final SessionStatus status;
  final String? token;

  /// True immediately after a new driver registers until they dismiss A7.
  final bool justRegistered;

  /// First name shown on A7 ("You're in, Ama") right after sign-up.
  final String? firstName;

  /// Signed in, but the sign-up code hasn't been entered yet: the router shows A8 · Verify.
  final bool needsVerification;

  bool get isAuthenticated => status == SessionStatus.authenticated;

  /// True when the signed-in account is a mechanic (US-23), who gets the
  /// mechanic screens (sheet M) instead of the driver's Garage. A token the
  /// app can't read counts as a driver, as every account did before #194.
  bool get isMechanic {
    final t = token;
    return isAuthenticated && t != null && roleFromToken(t) == 'mechanic';
  }

  @override
  List<Object?> get props => [
    status,
    token,
    justRegistered,
    firstName,
    needsVerification,
  ];
}
