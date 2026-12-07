import 'package:get_it/get_it.dart';

import '../../core/network/api_client.dart';
import '../service_logs/domain/repositories/service_logs_repository.dart';
import 'data/datasources/reminders_remote_datasource.dart';
import 'data/repositories/reminders_repository_impl.dart';
import 'domain/repositories/reminders_repository.dart';
import 'presentation/cubit/reminders_cubit.dart';

/// Registers the Reminders vertical slice (M-05, US-05 to US-07).
void registerRemindersFeature(GetIt sl) {
  sl.registerLazySingleton<RemindersRemoteDataSource>(
    () => RemindersRemoteDataSourceImpl(sl<ApiClient>()),
  );
  sl.registerLazySingleton<RemindersRepository>(
    () => RemindersRepositoryImpl(sl<RemindersRemoteDataSource>()),
  );
  sl.registerFactory<RemindersCubit>(
    () => RemindersCubit(
      sl<RemindersRepository>(),
      sl<ServiceLogsRepository>(),
    ),
  );
}
