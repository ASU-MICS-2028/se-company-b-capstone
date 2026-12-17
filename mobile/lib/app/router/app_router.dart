import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../core/network/network_info.dart';
import '../../core/result/result.dart';
import '../../core/session/session_cubit.dart';
import '../../core/session/session_state.dart';
import '../../core/sync/local_sync_database.dart';
import '../../core/sync/sync_queue_service.dart';
import '../../features/assistant/presentation/cubit/assistant_cubit.dart';
import '../../features/assistant/presentation/pages/assistant_page.dart';
import '../../features/auth/data/verification_api.dart';
import '../../features/auth/presentation/pages/forgot_password_page.dart';
import '../../features/auth/presentation/pages/verify_page.dart';
import '../../core/network/api_client.dart';
import '../../features/auth/presentation/bloc/auth_bloc.dart';
import '../../features/auth/presentation/cubit/account_cubit.dart';
import '../../features/auth/presentation/pages/account_created_page.dart';
import '../../features/auth/presentation/pages/account_page.dart';
import '../../features/auth/presentation/pages/login_page.dart';
import '../../features/auth/presentation/pages/signup_page.dart';
import '../../features/auth/presentation/pages/welcome_page.dart';
import '../../features/auth/presentation/pages/wrong_app_page.dart';
import '../../l10n/l10n.dart';
import '../../features/mechanics/domain/entities/geo_point.dart';
import '../../features/mechanics/domain/entities/search_query.dart';
import '../../features/mechanics/presentation/cubit/find_mechanic_cubit.dart';
import '../../features/mechanics/presentation/cubit/mechanic_profile_cubit.dart';
import '../../features/mechanics/presentation/cubit/my_requests_cubit.dart';
import '../../features/mechanics/presentation/cubit/request_service_cubit.dart';
import '../../features/mechanics/presentation/cubit/search_results_cubit.dart';
import '../../features/mechanics/presentation/pages/find_mechanic_page.dart';
import '../../features/mechanics/presentation/pages/mechanic_profile_page.dart';
import '../../features/mechanics/presentation/pages/my_requests_page.dart';
import '../../features/mechanics/presentation/widgets/active_request_card.dart';
import '../../features/mechanics/presentation/pages/request_sent_page.dart';
import '../../features/mechanics/presentation/pages/search_results_page.dart';
import '../../features/reminders/presentation/cubit/reminders_cubit.dart';
import '../../features/reminders/presentation/pages/reminders_page.dart';
import '../../features/service_logs/domain/entities/odometer_reading_entity.dart';
import '../../features/service_logs/domain/entities/service_log_entity.dart';
import '../../features/service_logs/domain/entities/service_log_inputs.dart';
import '../../features/service_logs/domain/repositories/service_logs_repository.dart';
import '../../features/service_logs/presentation/bloc/log_service_bloc.dart';
import '../../features/service_logs/presentation/bloc/log_service_event.dart';
import '../../features/service_logs/presentation/cubit/service_history_cubit.dart';
import '../../features/service_logs/presentation/pages/log_service_page.dart';
import '../../features/vehicles/presentation/bloc/add_vehicle_bloc.dart';
import '../../features/vehicles/presentation/bloc/add_vehicle_event.dart';
import '../../features/vehicles/presentation/cubit/garage_cubit.dart';
import '../../features/vehicles/presentation/cubit/vehicle_detail_cubit.dart';
import '../../features/vehicles/presentation/pages/add_vehicle_page.dart';
import '../../features/vehicles/presentation/pages/garage_page.dart';
import '../../features/vehicles/presentation/pages/vehicle_detail_page.dart';
import '../di/injection.dart';
import 'app_shell.dart';
import 'router_refresh.dart';

class AppRoutes {
  const AppRoutes._();

  static const String auth = '/auth';
  static const String login = '/login';
  static const String signup = '/signup';

  static const String accountCreated = '/account-created';
  static const String verify = '/verify';
  static const String forgotPassword = '/forgot-password';
  static const String garage = '/garage';
  static const String addVehicle = '/vehicles/add';
  static const String vehicleDetail = '/vehicles/:id';
  static const String logService = '/vehicles/:id/log-service';
  static const String vehicleReminders = '/vehicles/:id/reminders';
  static const String mechanics = '/mechanics';
  static const String mechanicResults = '/mechanics/results';

  /// F7 · Mechanic profile, e.g. `/mechanics/M01`.
  static String mechanicProfile(String id) =>
      '$mechanics/${Uri.encodeComponent(id)}';

  /// F12 · Request sent (#216), e.g. `/mechanics/M01/sent?name=…&demo=1`.
  static String requestSent(
    String id, {
    required String name,
    required bool isDemo,
  }) => Uri(
    path: '${mechanicProfile(id)}/sent',
    queryParameters: {'name': name, if (isDemo) 'demo': '1'},
  ).toString();
  static const String account = '/account';

  /// The driver's service requests and their answers.
  static const String myRequests = '/requests';
  static const String reminders = '/reminders';

  /// AutoCare assistant chat, full screen over the tabs.
  static const String assistant = '/assistant';

  /// A mechanic signed in here: the mechanic screens are in their own app
  /// (`mechanic/`), so this says where to go instead.
  static const String mechanicApp = '/use-mechanic-app';

  static String logServicePath(int vehicleId) =>
      '/vehicles/$vehicleId/log-service';

  static String vehicleRemindersPath(int vehicleId) =>
      '/vehicles/$vehicleId/reminders';
}

class AppRouter {
  const AppRouter._();

  static GoRouter create({
    required SessionCubit sessionCubit,
    bool requireAuth = true,
    String initialLocation = AppRoutes.garage,
    AuthBloc Function()? authBlocFactory,
    VerificationApi Function()? verificationApiFactory,
    AccountCubit Function()? accountCubitFactory,
    GarageCubit Function()? garageCubitFactory,
    VehicleDetailCubit Function()? vehicleDetailCubitFactory,
    AddVehicleBloc Function()? addVehicleBlocFactory,
    LogServiceBloc Function()? logServiceBlocFactory,
    ServiceHistoryCubit Function()? serviceHistoryCubitFactory,
    RemindersCubit Function()? remindersCubitFactory,
    FindMechanicCubit Function()? findMechanicCubitFactory,
    SearchResultsCubit Function(SearchQuery query)? searchResultsCubitFactory,
    MechanicProfileCubit Function(String mechanicId)?
    mechanicProfileCubitFactory,
    AssistantCubit Function()? assistantCubitFactory,
    RequestServiceCubit Function()? requestServiceCubitFactory,
    MyRequestsCubit Function()? myRequestsCubitFactory,
  }) {
    final refresh = GoRouterRefreshStream(sessionCubit.stream);
    final createAuthBloc = authBlocFactory ?? () => sl<AuthBloc>();
    final verificationApi =
        verificationApiFactory ?? () => VerificationApi(sl<ApiClient>());
    final createAccountCubit = accountCubitFactory ?? () => sl<AccountCubit>();
    final createGarageCubit = garageCubitFactory ?? () => sl<GarageCubit>();
    final createVehicleDetailCubit =
        vehicleDetailCubitFactory ?? () => sl<VehicleDetailCubit>();
    final createAddVehicleBloc =
        addVehicleBlocFactory ?? () => sl<AddVehicleBloc>();
    final createLogServiceBloc =
        logServiceBlocFactory ?? () => sl<LogServiceBloc>();
    final createServiceHistoryCubit =
        serviceHistoryCubitFactory ??
        () => sl.isRegistered<ServiceHistoryCubit>()
            ? sl<ServiceHistoryCubit>()
            : _fallbackServiceHistoryCubit();
    final RemindersCubit Function()? createRemindersCubit =
        remindersCubitFactory ??
        (sl.isRegistered<RemindersCubit>() ? () => sl<RemindersCubit>() : null);
    final createFindMechanicCubit =
        findMechanicCubitFactory ?? () => sl<FindMechanicCubit>();
    final createSearchResultsCubit =
        searchResultsCubitFactory ??
        (query) => sl<SearchResultsCubit>(param1: query);
    final createMechanicProfileCubit =
        mechanicProfileCubitFactory ??
        (id) => sl<MechanicProfileCubit>(param1: id);
    final createAssistantCubit =
        assistantCubitFactory ?? () => sl<AssistantCubit>();
    // Lazy: only built when the driver taps "Request service" (F11).
    final createRequestServiceCubit =
        requestServiceCubitFactory ?? () => sl<RequestServiceCubit>();
    final createMyRequestsCubit =
        myRequestsCubitFactory ?? () => sl<MyRequestsCubit>();
    // Tests that build the Garage without the requests feature leave it out.
    final myRequestsAvailable =
        myRequestsCubitFactory != null || sl.isRegistered<MyRequestsCubit>();

    return GoRouter(
      initialLocation: initialLocation,
      refreshListenable: refresh,
      redirect: (context, state) {
        if (!requireAuth) return null;
        final session = sessionCubit.state;
        if (session.status == SessionStatus.unknown) return null;

        final location = state.matchedLocation;
        final isPublicAuthRoute =
            location == AppRoutes.auth ||
            location == AppRoutes.login ||
            location == AppRoutes.signup ||
            location == AppRoutes.forgotPassword;

        if (!session.isAuthenticated) {
          return isPublicAuthRoute ? null : AppRoutes.auth;
        }

        if (session.needsVerification) {
          return location == AppRoutes.verify ? null : AppRoutes.verify;
        }

        // Mechanics have their own app (`mechanic/`). One who signs in here
        // only sees where to go instead; the server checks the role anyway.
        if (session.isMechanic) {
          return location == AppRoutes.mechanicApp
              ? null
              : AppRoutes.mechanicApp;
        }
        if (location == AppRoutes.mechanicApp) return AppRoutes.garage;

        if (session.justRegistered) {
          return location == AppRoutes.accountCreated
              ? null
              : AppRoutes.accountCreated;
        }

        if (isPublicAuthRoute ||
            location == AppRoutes.accountCreated ||
            location == AppRoutes.verify) {
          return AppRoutes.garage;
        }

        return null;
      },
      routes: [
        GoRoute(
          path: AppRoutes.mechanicApp,
          builder: (context, state) => WrongAppPage(
            title: context.l10n.wrongAppMechanicTitle,
            body: context.l10n.wrongAppMechanicBody,
            onLogOut: sessionCubit.signedOut,
          ),
        ),
        GoRoute(
          path: AppRoutes.auth,
          builder: (context, state) => const WelcomePage(),
        ),
        GoRoute(
          path: AppRoutes.login,
          builder: (context, state) => BlocProvider<AuthBloc>(
            create: (_) => createAuthBloc(),
            child: LoginPage(
              onForgotPassword: () => context.go(AppRoutes.forgotPassword),
            ),
          ),
        ),
        GoRoute(
          path: AppRoutes.signup,
          builder: (context, state) => BlocProvider<AuthBloc>(
            create: (_) => createAuthBloc(),
            child: const SignupPage(),
          ),
        ),
        GoRoute(
          path: AppRoutes.verify,
          builder: (context, state) => VerifyPage(api: verificationApi()),
        ),
        GoRoute(
          path: AppRoutes.forgotPassword,
          builder: (context, state) => ForgotPasswordPage(
            api: verificationApi(),
            onBack: () => context.go(AppRoutes.login),
          ),
        ),
        GoRoute(
          path: AppRoutes.accountCreated,
          builder: (context, state) => const AccountCreatedPage(),
        ),
        GoRoute(
          path: AppRoutes.assistant,
          pageBuilder: (context, state) => MaterialPage(
            key: state.pageKey,
            fullscreenDialog: true,
            child: BlocProvider<AssistantCubit>(
              create: (_) => createAssistantCubit()..resume(),
              child: AssistantPage(
                onClose: () => context.canPop()
                    ? context.pop()
                    : context.go(AppRoutes.garage),
                onFindMechanic: () => context.go(AppRoutes.mechanics),
                // The chat is saved and reopens from the assistant button.
                onOpenMechanic: (id) =>
                    context.go(AppRoutes.mechanicProfile(id)),
              ),
            ),
          ),
        ),
        GoRoute(
          path: AppRoutes.addVehicle,
          builder: (context, state) => BlocProvider<AddVehicleBloc>(
            create: (_) =>
                createAddVehicleBloc()
                  ..add(const AddVehicleCatalogueRequested()),
            child: const AddVehiclePage(),
          ),
        ),
        GoRoute(
          path: AppRoutes.logService,
          builder: (context, state) {
            final id = int.tryParse(state.pathParameters['id'] ?? '') ?? 0;
            final args = state.extra is LogServiceRouteArgs
                ? state.extra! as LogServiceRouteArgs
                : null;
            return BlocProvider<LogServiceBloc>(
              create: (_) => createLogServiceBloc()
                ..add(
                  LogServiceInitialized(
                    vehicleId: id,
                    vehicleTitle: args?.vehicleTitle ?? '',
                    latestOdometerKm: args?.latestOdometerKm,
                    latestOdometerDate: args?.latestOdometerDate,
                  ),
                ),
              child: const LogServicePage(),
            );
          },
        ),
        GoRoute(
          path: AppRoutes.vehicleReminders,
          builder: (context, state) {
            final id = int.tryParse(state.pathParameters['id'] ?? '') ?? 0;
            final args = state.extra is RemindersRouteArgs
                ? state.extra! as RemindersRouteArgs
                : const RemindersRouteArgs(vehicleTitle: '');
            return BlocProvider<RemindersCubit>(
              create: (_) =>
                  (createRemindersCubit ?? () => sl<RemindersCubit>())()
                    ..loadReminders(id, isMinderVehicle: args.isMinderVehicle),
              child: RemindersPage(vehicleId: id, args: args),
            );
          },
        ),
        GoRoute(
          path: AppRoutes.myRequests,
          builder: (context, state) => BlocProvider<MyRequestsCubit>(
            create: (_) => createMyRequestsCubit()..load(),
            child: MyRequestsPage(
              onBack: () => context.canPop()
                  ? context.pop()
                  : context.go(AppRoutes.account),
              onFindMechanic: () => context.go(AppRoutes.mechanics),
            ),
          ),
        ),
        GoRoute(
          path: AppRoutes.vehicleDetail,
          builder: (context, state) {
            final id = int.tryParse(state.pathParameters['id'] ?? '') ?? 0;
            return MultiBlocProvider(
              providers: [
                BlocProvider<VehicleDetailCubit>(
                  create: (_) => createVehicleDetailCubit()..loadVehicle(id),
                ),
                BlocProvider<ServiceHistoryCubit>(
                  create: (_) => createServiceHistoryCubit()..loadHistory(id),
                ),
                if (createRemindersCubit != null)
                  BlocProvider<RemindersCubit>(
                    create: (_) => createRemindersCubit(),
                  ),
              ],
              child: VehicleDetailPage(vehicleId: id),
            );
          },
        ),
        StatefulShellRoute.indexedStack(
          builder: (context, state, navigationShell) =>
              AppShell(navigationShell: navigationShell),
          branches: [
            StatefulShellBranch(
              routes: [
                GoRoute(
                  path: AppRoutes.garage,
                  builder: (context, state) => BlocProvider<GarageCubit>(
                    create: (_) => createGarageCubit()..loadGarage(),
                    child: GaragePage(
                      activeRequest: myRequestsAvailable
                          ? BlocProvider<MyRequestsCubit>(
                              create: (_) => createMyRequestsCubit()..load(),
                              child: ActiveRequestCard(
                                onOpen: () =>
                                    context.push(AppRoutes.myRequests),
                              ),
                            )
                          : null,
                    ),
                  ),
                ),
              ],
            ),
            StatefulShellBranch(
              routes: [
                GoRoute(
                  path: AppRoutes.mechanics,
                  builder: (context, state) => BlocProvider<FindMechanicCubit>(
                    create: (_) => createFindMechanicCubit()..load(),
                    child: FindMechanicPage(
                      onSearch: (query, serviceLabel) => context.push(
                        Uri(
                          path: AppRoutes.mechanicResults,
                          queryParameters: {
                            'service': query.serviceId,
                            'label': serviceLabel,
                            // US-09: coordinates travel in `extra`, never
                            // in the route URL.
                            if (query.location == null)
                              'neighbourhood': query.neighbourhood
                            else
                              'near': 'me',
                            'radius': '${query.radiusKm}',
                          },
                        ).toString(),
                        extra: query.location,
                      ),
                    ),
                  ),
                  routes: [
                    GoRoute(
                      path: 'results',
                      // A "near me" link without a position (e.g. restored
                      // after the app was killed) starts again at F1.
                      redirect: (context, state) =>
                          state.uri.queryParameters['near'] == 'me' &&
                              state.extra is! GeoPoint
                          ? AppRoutes.mechanics
                          : null,
                      builder: (context, state) {
                        final params = state.uri.queryParameters;
                        final location = state.extra is GeoPoint
                            ? state.extra! as GeoPoint
                            : null;
                        final query = SearchQuery(
                          serviceId: params['service'] ?? '',
                          neighbourhood: params['neighbourhood'] ?? '',
                          radiusKm: int.tryParse(params['radius'] ?? '') ?? 10,
                          location: location,
                        );
                        final label = params['label'] ?? 'Mechanics';
                        return MultiBlocProvider(
                          providers: [
                            BlocProvider<SearchResultsCubit>(
                              create: (_) =>
                                  createSearchResultsCubit(query)
                                    ..search(query),
                            ),
                            BlocProvider<RequestServiceCubit>(
                              create: (_) => createRequestServiceCubit(),
                            ),
                          ],
                          child: SearchResultsPage(
                            serviceLabel: label,
                            onBack: () => context.pop(),
                            // The profile keeps the search's service, so
                            // F11 can ask for it (#216).
                            onOpenMechanic: (id) => context.push(
                              Uri(
                                path: AppRoutes.mechanicProfile(id),
                                queryParameters: {
                                  'service': query.serviceId,
                                  'label': label,
                                  if (location == null)
                                    'neighbourhood': query.neighbourhood,
                                },
                              ).toString(),
                            ),
                            onRequestSent: (id, name, isDemo) => context.push(
                              AppRoutes.requestSent(
                                id,
                                name: name,
                                isDemo: isDemo,
                              ),
                            ),
                          ),
                        );
                      },
                    ),
                    // After 'results', so "results" is never read as an id.
                    GoRoute(
                      path: ':mechanicId',
                      builder: (context, state) {
                        final id = state.pathParameters['mechanicId']!;
                        final params = state.uri.queryParameters;
                        return MultiBlocProvider(
                          providers: [
                            BlocProvider<MechanicProfileCubit>(
                              create: (_) =>
                                  createMechanicProfileCubit(id)..load(),
                            ),
                            BlocProvider<RequestServiceCubit>(
                              create: (_) => createRequestServiceCubit(),
                            ),
                          ],
                          child: MechanicProfilePage(
                            onBack: () => context.canPop()
                                ? context.pop()
                                : context.go(AppRoutes.mechanics),
                            serviceId: params['service'],
                            serviceLabel: params['label'],
                            neighbourhood: params['neighbourhood'],
                            onRequestSent: (id, name, isDemo) => context.push(
                              AppRoutes.requestSent(
                                id,
                                name: name,
                                isDemo: isDemo,
                              ),
                            ),
                          ),
                        );
                      },
                      routes: [
                        GoRoute(
                          path: 'sent',
                          builder: (context, state) => RequestSentPage(
                            name: state.uri.queryParameters['name'] ?? '',
                            isDemo: state.uri.queryParameters['demo'] == '1',
                            onBack: () => context.canPop()
                                ? context.pop()
                                : context.go(AppRoutes.mechanics),
                            onBackToMechanics: () =>
                                context.go(AppRoutes.mechanics),
                            onViewRequests: () =>
                                context.push(AppRoutes.myRequests),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ],
            ),
            StatefulShellBranch(
              routes: [
                GoRoute(
                  path: AppRoutes.account,
                  builder: (context, state) => BlocProvider<AccountCubit>(
                    create: (_) => createAccountCubit()..loadProfile(),
                    child: AccountPage(
                      onMyRequests: () => context.push(AppRoutes.myRequests),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ],
    );
  }
}

ServiceHistoryCubit _fallbackServiceHistoryCubit() {
  final syncQueue = SyncQueueService(
    store: InMemoryLocalSyncStore(),
    networkInfo: _StaticOfflineNetworkInfo(),
    startConnectivityListener: false,
  );
  return ServiceHistoryCubit(_EmptyServiceLogsRepository(), syncQueue);
}

class _StaticOfflineNetworkInfo implements NetworkInfo {
  @override
  Future<bool> get isConnected async => false;

  @override
  Stream<bool> get onStatusChanged => const Stream<bool>.empty();
}

class _EmptyServiceLogsRepository implements ServiceLogsRepository {
  @override
  Future<Result<List<ServiceLogEntity>>> listServiceLogs(int vehicleId) async =>
      const Success<List<ServiceLogEntity>>([]);

  @override
  Future<Result<SaveServiceLogOutcome>> saveServiceLog(
    int vehicleId,
    CreateServiceLogInput input,
  ) async => const Success(SaveServiceLogOutcome());

  @override
  Future<Result<List<OdometerReadingEntity>>> listOdometerReadings(
    int vehicleId,
  ) async => const Success<List<OdometerReadingEntity>>([]);

  @override
  Future<Result<SaveOdometerReadingOutcome>> saveOdometerReading(
    int vehicleId,
    CreateOdometerReadingInput input,
  ) async => const Success(SaveOdometerReadingOutcome());
}
