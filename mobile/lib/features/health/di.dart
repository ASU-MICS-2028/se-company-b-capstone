import 'package:get_it/get_it.dart';

import '../../core/network/api_client.dart';
import 'data/datasources/health_remote_datasource.dart';
import 'data/repositories/health_repository_impl.dart';
import 'domain/repositories/health_repository.dart';
import 'domain/usecases/get_health_status.dart';
import 'presentation/bloc/health_bloc.dart';

/// Registers the health feature into [sl]. Follow this pattern in each new
/// feature (`features/<name>/di.dart`) to avoid merge conflicts in `injection.dart`.
void registerHealthFeature(GetIt sl) {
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
