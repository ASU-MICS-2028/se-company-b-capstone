import 'package:get_it/get_it.dart';

import '../../core/network/api_client.dart';
import '../../core/network/network_info.dart';
import '../../core/sync/local_sync_database.dart';
import '../../core/sync/sync_queue_service.dart';
import 'data/datasources/service_logs_remote_datasource.dart';
import 'data/repositories/service_logs_repository_impl.dart';
import 'domain/repositories/service_logs_repository.dart';
import 'presentation/bloc/log_service_bloc.dart';
import 'presentation/cubit/service_history_cubit.dart';

/// Registers the Service Logs & Odometer vertical slice (M-04, US-04, ADR-007).
void registerServiceLogsFeature(GetIt sl) {
  sl.registerLazySingleton<ServiceLogsRemoteDataSource>(
    () => ServiceLogsRemoteDataSourceImpl(sl<ApiClient>()),
  );
  // Registered eagerly-capable as a singleton; initDependencies triggers instantiation
  // so SyncQueueService executors are always wired on startup.
  sl.registerSingleton<ServiceLogsRepository>(
    ServiceLogsRepositoryImpl(
      remote: sl<ServiceLogsRemoteDataSource>(),
      localStore: sl<LocalSyncStore>(),
      syncQueue: sl<SyncQueueService>(),
      networkInfo: sl<NetworkInfo>(),
    ),
  );
  sl.registerFactory<LogServiceBloc>(
    () => LogServiceBloc(sl<ServiceLogsRepository>()),
  );
  sl.registerFactory<ServiceHistoryCubit>(
    () => ServiceHistoryCubit(
      sl<ServiceLogsRepository>(),
      sl<SyncQueueService>(),
    ),
  );
}
