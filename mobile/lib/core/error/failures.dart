import 'package:equatable/equatable.dart';

/// Domain-level failure returned inside [Err] instead of leaking transport exceptions.
sealed class Failure extends Equatable {
  const Failure(this.message, {this.code});

  final String message;
  final String? code;

  @override
  List<Object?> get props => [message, code];
}

class NetworkFailure extends Failure {
  const NetworkFailure([
    super.message = 'Unable to reach the server',
  ]); // l10n-ignore: shown via failureMessage
}

class ServerFailure extends Failure {
  const ServerFailure(super.message, {super.code, this.statusCode});

  final int? statusCode;

  @override
  List<Object?> get props => [message, code, statusCode];
}

class AuthFailure extends Failure {
  const AuthFailure(super.message, {super.code});
}

class ValidationFailure extends Failure {
  const ValidationFailure(super.message, {super.code, this.details});

  final Object? details;

  @override
  List<Object?> get props => [message, code, details];
}

class CacheFailure extends Failure {
  const CacheFailure(super.message);
}

/// The phone's location could not be used: off, denied, or not found in time.
class LocationFailure extends Failure {
  const LocationFailure(super.message, {super.code});
}
