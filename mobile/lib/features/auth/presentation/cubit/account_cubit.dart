import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/result/result.dart';
import '../../../../core/session/session_cubit.dart';
import '../../domain/repositories/auth_repository.dart';
import 'account_state.dart';

class AccountCubit extends Cubit<AccountState> {
  AccountCubit({
    required AuthRepository authRepository,
    required SessionCubit sessionCubit,
  }) : _authRepository = authRepository,
       _sessionCubit = sessionCubit,
       super(const AccountState());

  final AuthRepository _authRepository;
  final SessionCubit _sessionCubit;

  Future<void> loadProfile() async {
    emit(state.copyWith(status: AccountStatus.loading, clearError: true));
    final result = await _authRepository.getCurrentUser();
    switch (result) {
      case Success(:final value):
        emit(
          state.copyWith(
            status: AccountStatus.loaded,
            user: value,
            clearError: true,
          ),
        );
      case Err(:final failure):
        emit(
          state.copyWith(
            status: AccountStatus.error,
            errorMessage: failure.message,
          ),
        );
    }
  }

  Future<void> logOut() => _sessionCubit.signedOut();
}
