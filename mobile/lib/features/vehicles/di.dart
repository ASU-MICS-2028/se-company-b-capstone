import 'package:get_it/get_it.dart';

import '../../core/network/api_client.dart';
import 'data/datasources/vehicles_remote_datasource.dart';
import 'data/repositories/vehicles_repository_impl.dart';
import 'domain/repositories/vehicles_repository.dart';
import 'presentation/bloc/add_vehicle_bloc.dart';
import 'presentation/cubit/garage_cubit.dart';
import 'presentation/cubit/vehicle_detail_cubit.dart';

void registerVehiclesFeature(GetIt sl) {
  sl.registerLazySingleton<VehiclesRemoteDataSource>(
    () => VehiclesRemoteDataSourceImpl(sl<ApiClient>()),
  );
  sl.registerLazySingleton<VehiclesRepository>(
    () => VehiclesRepositoryImpl(sl<VehiclesRemoteDataSource>()),
  );
  sl.registerFactory<GarageCubit>(
    () => GarageCubit(sl<VehiclesRepository>()),
  );
  sl.registerFactory<VehicleDetailCubit>(
    () => VehicleDetailCubit(sl<VehiclesRepository>()),
  );
  sl.registerFactory<AddVehicleBloc>(
    () => AddVehicleBloc(sl<VehiclesRepository>()),
  );
}
