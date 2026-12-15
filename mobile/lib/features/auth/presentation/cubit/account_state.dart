import 'package:equatable/equatable.dart';

import '../../../../core/error/failures.dart';
import '../../domain/entities/user_entity.dart';

enum AccountStatus { initial, loading, loaded, error }

class AccountState extends Equatable {
  const AccountState({
    this.status = AccountStatus.initial,
    this.user,
    this.error,
  });

  final AccountStatus status;
  final UserEntity? user;
  final Failure? error;

  AccountState copyWith({
    AccountStatus? status,
    UserEntity? user,
    Failure? error,
    bool clearError = false,
  }) {
    return AccountState(
      status: status ?? this.status,
      user: user ?? this.user,
      error: clearError ? null : (error ?? this.error),
    );
  }

  @override
  List<Object?> get props => [status, user, error];
}
