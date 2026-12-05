import 'package:get_it/get_it.dart';

import '../../core/network/api_client.dart';
import 'data/datasources/mechanics_remote_datasource.dart';
import 'data/repositories/mechanics_repository_impl.dart';
import 'domain/entities/search_query.dart';
import 'domain/repositories/mechanics_repository.dart';
import 'domain/usecases/get_search_options.dart';
import 'domain/usecases/search_mechanics.dart';
import 'presentation/cubit/find_mechanic_cubit.dart';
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
  sl.registerFactory<FindMechanicCubit>(
    () => FindMechanicCubit(getSearchOptions: sl<GetSearchOptions>()),
  );
  // Created per search: `sl<SearchResultsCubit>(param1: query)`.
  sl.registerFactoryParam<SearchResultsCubit, SearchQuery, void>(
    (query, _) => SearchResultsCubit(
      searchMechanics: sl<SearchMechanics>(),
      query: query,
    ),
  );
}
