import 'package:equatable/equatable.dart';

enum SessionStatus { unknown, authenticated, unauthenticated }

class SessionState extends Equatable {
  const SessionState._(this.status, {this.token});

  const SessionState.unknown() : this._(SessionStatus.unknown);

  const SessionState.authenticated(String token)
    : this._(SessionStatus.authenticated, token: token);

  const SessionState.unauthenticated() : this._(SessionStatus.unauthenticated);

  final SessionStatus status;
  final String? token;

  bool get isAuthenticated => status == SessionStatus.authenticated;

  @override
  List<Object?> get props => [status, token];
}
