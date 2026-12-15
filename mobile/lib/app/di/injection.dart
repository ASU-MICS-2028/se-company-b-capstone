import 'package:get_it/get_it.dart';
import 'package:http/http.dart' as http;

import '../../core/comfort/comfort_cubit.dart';
import '../../core/comfort/comfort_storage.dart';
import '../../core/config/env.dart';
import '../../core/network/api_client.dart';
import '../../core/network/network_info.dart';
import '../../core/session/session_cubit.dart';
import '../../core/session/session_refresher.dart';
import '../../core/storage/refresh_token_store.dart';
import '../../core/storage/token_storage.dart';
import '../../core/sync/local_sync_database.dart';
import '../../core/sync/sync_cubit.dart';
import '../../core/sync/sync_queue_service.dart';
import '../../features/auth/di.dart';
import '../../features/health/di.dart';
import '../../features/mechanic_app/di.dart';
import '../../features/mechanics/di.dart';
import '../../features/reminders/di.dart';
import '../../features/service_logs/di.dart';
import '../../features/vehicles/di.dart';

final GetIt sl = GetIt.instance;

/// Registers core infrastructure and feature modules.
///
/// Each feature defines its own `register<Name>Feature(sl)` function inside
/// `features/<name>/di.dart` to keep this file conflict-free across contributors.
void initDependencies({String baseUrl = AppEnv.apiBaseUrl}) {
  if (sl.isRegistered<ApiClient>()) {
    return;
  }

  // Core
  sl.registerLazySingleton<http.Client>(http.Client.new);
  sl.registerLazySingleton<TokenStorage>(SecureTokenStorage.new);
  sl.registerLazySingleton<RefreshTokenStore>(RefreshTokenStore.new);
  sl.registerLazySingleton<SessionRefresher>(
    () => SessionRefresher(
      client: sl<http.Client>(),
      baseUrl: baseUrl,
      store: sl<RefreshTokenStore>(),
      session: () => sl<SessionCubit>(),
    ),
  );
  sl.registerLazySingleton<SessionCubit>(
    () => SessionCubit(
      sl<TokenStorage>(),
      refreshStore: sl<RefreshTokenStore>(),
      revoke: (token) => sl<SessionRefresher>().revoke(token),
    ),
  );
  sl.registerLazySingleton<ComfortStorage>(PrefsComfortStorage.new);
  sl.registerLazySingleton<ComfortCubit>(
    () => ComfortCubit(sl<ComfortStorage>()),
  );
  sl.registerLazySingleton<NetworkInfo>(ConnectivityNetworkInfo.new);
  sl.registerLazySingleton<LocalSyncStore>(SqliteLocalSyncStore.new);
  sl.registerLazySingleton<SyncQueueService>(
    () => SyncQueueService(
      store: sl<LocalSyncStore>(),
      networkInfo: sl<NetworkInfo>(),
    ),
  );
  sl.registerLazySingleton<SyncCubit>(() => SyncCubit(sl<SyncQueueService>()));
  sl.registerLazySingleton<ApiClient>(
    () => ApiClient(
      client: sl<http.Client>(),
      baseUrl: baseUrl,
      tokenProvider: () => sl<TokenStorage>().readToken(),
      onRefresh: () => sl<SessionRefresher>().refresh(),
      onUnauthorized: () => sl<SessionCubit>().signedOut(),
      onVerificationRequired: () async =>
          sl<SessionCubit>().verificationRequired(),
    ),
  );

  // Features
  registerAuthFeature(sl);
  registerVehiclesFeature(sl);
  registerServiceLogsFeature(sl);
  registerRemindersFeature(sl);
  registerHealthFeature(sl);
  registerMechanicsFeature(sl);
  registerMechanicAppFeature(sl);
}
