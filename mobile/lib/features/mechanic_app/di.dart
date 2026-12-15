import 'package:get_it/get_it.dart';

import '../../core/network/api_client.dart';
import 'data/my_listing_remote_datasource.dart';
import 'data/my_listing_repository_impl.dart';
import 'domain/repositories/my_listing_repository.dart';
import 'presentation/cubit/my_listing_cubit.dart';

/// Registers the mechanic's own screens (#194, Figma sheet M) into [sl].
void registerMechanicAppFeature(GetIt sl) {
  sl.registerLazySingleton<MyListingRemoteDataSource>(
    () => MyListingRemoteDataSourceImpl(sl<ApiClient>()),
  );
  sl.registerLazySingleton<MyListingRepository>(
    () => MyListingRepositoryImpl(sl<MyListingRemoteDataSource>()),
  );
  sl.registerFactory<MyListingCubit>(
    () => MyListingCubit(sl<MyListingRepository>()),
  );
}
