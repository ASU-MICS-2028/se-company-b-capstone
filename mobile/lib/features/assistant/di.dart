import 'package:get_it/get_it.dart';

import '../../core/network/api_client.dart';
import '../../core/session/session_cubit.dart';
import '../../core/session/token_claims.dart';
import '../mechanics/domain/usecases/get_current_location.dart';
import 'data/assistant_history.dart';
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
  // One per opening of the assistant; it resumes the open chat itself.
  // Chats are kept per signed-in user (token `sub`).
  sl.registerFactory<AssistantCubit>(() {
    final token = sl<SessionCubit>().state.token;
    final user = token == null ? null : subjectFromToken(token);
    return AssistantCubit(
      sl<AssistantRepository>(),
      AssistantHistory(user ?? 'signed-out'),
      sl<GetCurrentLocation>(),
    );
  });
}
