import 'package:get_it/get_it.dart';

import '../../core/network/api_client.dart';
import 'data/datasources/mechanics_remote_datasource.dart';
import 'data/repositories/geolocator_device_location.dart';
import 'data/repositories/mechanics_repository_impl.dart';
import 'domain/entities/search_query.dart';
import 'domain/repositories/device_location.dart';
import 'domain/repositories/mechanics_repository.dart';
import 'domain/usecases/get_current_location.dart';
import 'domain/usecases/get_mechanic_profile.dart';
import 'domain/usecases/get_search_options.dart';
import 'domain/usecases/request_service.dart';
import 'domain/usecases/search_mechanics.dart';
import 'presentation/cubit/find_mechanic_cubit.dart';
import 'presentation/cubit/mechanic_profile_cubit.dart';
import 'presentation/cubit/my_requests_cubit.dart';
import 'presentation/cubit/request_service_cubit.dart';
import 'presentation/cubit/search_results_cubit.dart';

/// Registers the mechanics feature (US-08 to US-11) into [sl].
void registerMechanicsFeature(GetIt sl) {
  sl.registerLazySingleton<MechanicsRemoteDataSource>(
    () => MechanicsRemoteDataSourceImpl(sl<ApiClient>()),
  );
  sl.registerLazySingleton<MechanicsRepository>(
    () => MechanicsRepositoryImpl(sl<MechanicsRemoteDataSource>()),
  );
  sl.registerLazySingleton<GetSearchOptions>(
    () => GetSearchOptions(sl<MechanicsRepository>()),
  );
  sl.registerLazySingleton<SearchMechanics>(
    () => SearchMechanics(sl<MechanicsRepository>()),
  );
  sl.registerLazySingleton<GetMechanicProfile>(
    () => GetMechanicProfile(sl<MechanicsRepository>()),
  );
  sl.registerLazySingleton<RequestService>(
    () => RequestService(sl<MechanicsRepository>()),
  );
  sl.registerLazySingleton<DeviceLocation>(
    () => const GeolocatorDeviceLocation(),
  );
  sl.registerLazySingleton<GetCurrentLocation>(
    () => GetCurrentLocation(sl<DeviceLocation>()),
  );
  sl.registerFactory<FindMechanicCubit>(
    () => FindMechanicCubit(
      getSearchOptions: sl<GetSearchOptions>(),
      getCurrentLocation: sl<GetCurrentLocation>(),
    ),
  );
  // Created per search: `sl<SearchResultsCubit>(param1: query)`.
  sl.registerFactoryParam<SearchResultsCubit, SearchQuery, void>(
    (query, _) => SearchResultsCubit(
      searchMechanics: sl<SearchMechanics>(),
      query: query,
    ),
  );
  // Created per profile: `sl<MechanicProfileCubit>(param1: mechanicId)`.
  sl.registerFactoryParam<MechanicProfileCubit, String, void>(
    (mechanicId, _) => MechanicProfileCubit(
      getMechanicProfile: sl<GetMechanicProfile>(),
      mechanicId: mechanicId,
    ),
  );
  sl.registerFactory<RequestServiceCubit>(
    () => RequestServiceCubit(requestService: sl<RequestService>()),
  );
  sl.registerFactory<MyRequestsCubit>(
    () => MyRequestsCubit(sl<MechanicsRepository>()),
  );
}
