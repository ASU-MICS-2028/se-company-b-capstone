import 'package:get_it/get_it.dart';

import '../../core/network/api_client.dart';
import '../../core/session/session_cubit.dart';
import '../../core/sync/sync_queue_service.dart';
import 'data/datasources/auth_remote_datasource.dart';
import 'data/repositories/auth_repository_impl.dart';
import 'domain/repositories/auth_repository.dart';
import 'presentation/bloc/auth_bloc.dart';
import 'presentation/cubit/account_cubit.dart';

void registerAuthFeature(GetIt sl) {
  sl.registerLazySingleton<AuthRemoteDataSource>(
    () => AuthRemoteDataSourceImpl(sl<ApiClient>()),
  );
  sl.registerLazySingleton<AuthRepository>(
    () => AuthRepositoryImpl(sl<AuthRemoteDataSource>()),
  );
  sl.registerFactory<AuthBloc>(
    () => AuthBloc(
      authRepository: sl<AuthRepository>(),
      sessionCubit: sl<SessionCubit>(),
    ),
  );
  sl.registerFactory<AccountCubit>(
    () => AccountCubit(
      authRepository: sl<AuthRepository>(),
      sessionCubit: sl<SessionCubit>(),
      clearLocalData: sl<SyncQueueService>().clearAll,
    ),
  );
}
