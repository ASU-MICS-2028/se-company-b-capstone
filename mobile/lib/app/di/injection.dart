import 'package:get_it/get_it.dart';
import 'package:http/http.dart' as http;

import '../../core/config/env.dart';
import '../../core/network/api_client.dart';
import '../../features/health/data/datasources/health_remote_datasource.dart';
import '../../features/health/data/repositories/health_repository_impl.dart';
import '../../features/health/domain/repositories/health_repository.dart';
import '../../features/health/domain/usecases/get_health_status.dart';
import '../../features/health/presentation/bloc/health_bloc.dart';

final GetIt sl = GetIt.instance;

/// Registers core infrastructure and feature dependencies.
///
/// Register new features here in layers: data source -> repository -> use cases -> BLoC.
void initDependencies({String baseUrl = AppEnv.apiBaseUrl}) {
  if (sl.isRegistered<ApiClient>()) {
    return;
  }

  // Core
  sl.registerLazySingleton<http.Client>(http.Client.new);
  sl.registerLazySingleton<ApiClient>(
    () => ApiClient(client: sl<http.Client>(), baseUrl: baseUrl),
  );

  // Feature: health
  sl.registerLazySingleton<HealthRemoteDataSource>(
    () => HealthRemoteDataSourceImpl(sl<ApiClient>()),
  );
  sl.registerLazySingleton<HealthRepository>(
    () => HealthRepositoryImpl(sl<HealthRemoteDataSource>()),
  );
  sl.registerLazySingleton<GetHealthStatus>(
    () => GetHealthStatus(sl<HealthRepository>()),
  );
  sl.registerFactory<HealthBloc>(
    () => HealthBloc(getHealthStatus: sl<GetHealthStatus>()),
  );
}
