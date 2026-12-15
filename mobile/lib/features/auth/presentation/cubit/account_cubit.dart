import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/result/result.dart';
import '../../../../core/session/session_cubit.dart';
import '../../domain/repositories/auth_repository.dart';
import 'account_state.dart';

class AccountCubit extends Cubit<AccountState> {
  AccountCubit({
    required AuthRepository authRepository,
    required SessionCubit sessionCubit,
    Future<void> Function()? clearLocalData,
  }) : _authRepository = authRepository,
       _sessionCubit = sessionCubit,
       _clearLocalData = clearLocalData,
       super(const AccountState());

  final AuthRepository _authRepository;
  final SessionCubit _sessionCubit;
  final Future<void> Function()? _clearLocalData;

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
        emit(state.copyWith(status: AccountStatus.error, error: failure));
    }
  }

  Future<Result<void>> deleteAccount({
    required String password,
    required bool allowRestore,
  }) => _authRepository.deleteAccount(
    password: password,
    allowRestore: allowRestore,
  );

  Future<void> finishDeletion() async {
    try {
      await _clearLocalData?.call();
    } finally {
      await logOut();
    }
  }

  Future<void> logOut() => _sessionCubit.signedOut();
}
