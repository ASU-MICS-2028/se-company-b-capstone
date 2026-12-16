import 'package:get_it/get_it.dart';

import 'package:autocare_mobile/core/network/api_client.dart';
import 'data/job_requests_remote_datasource.dart';
import 'data/job_requests_repository_impl.dart';
import 'data/my_listing_remote_datasource.dart';
import 'data/my_listing_repository_impl.dart';
import 'domain/repositories/job_requests_repository.dart';
import 'domain/repositories/my_listing_repository.dart';
import 'presentation/cubit/my_listing_cubit.dart';
import 'presentation/cubit/requests_cubit.dart';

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
  sl.registerLazySingleton<JobRequestsRemoteDataSource>(
    () => JobRequestsRemoteDataSourceImpl(sl<ApiClient>()),
  );
  sl.registerLazySingleton<JobRequestsRepository>(
    () => JobRequestsRepositoryImpl(sl<JobRequestsRemoteDataSource>()),
  );
  sl.registerFactory<RequestsCubit>(
    () => RequestsCubit(sl<JobRequestsRepository>()),
  );
}
