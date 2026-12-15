import 'package:get_it/get_it.dart';

import '../../core/network/api_client.dart';
import 'data/datasources/assistant_remote_datasource.dart';
import 'data/repositories/assistant_repository_impl.dart';
import 'domain/repositories/assistant_repository.dart';
import 'presentation/cubit/assistant_cubit.dart';

/// Registers the AutoCare assistant chat into [sl].
void registerAssistantFeature(GetIt sl) {
  sl.registerLazySingleton<AssistantRemoteDataSource>(
    () => AssistantRemoteDataSource(sl<ApiClient>()),
  );
  sl.registerLazySingleton<AssistantRepository>(
    () => AssistantRepositoryImpl(sl<AssistantRemoteDataSource>()),
  );
  // A fresh conversation every time the assistant opens.
  sl.registerFactory<AssistantCubit>(
    () => AssistantCubit(sl<AssistantRepository>()),
  );
}
