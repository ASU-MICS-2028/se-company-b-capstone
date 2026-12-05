import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../core/session/session_cubit.dart';
import '../../core/session/session_state.dart';
import '../../core/widgets/app_feedback.dart';
import '../../features/health/presentation/bloc/health_bloc.dart';
import '../../features/health/presentation/bloc/health_event.dart';
import '../../features/health/presentation/pages/home_page.dart';
import '../../features/mechanics/domain/entities/geo_point.dart';
import '../../features/mechanics/domain/entities/search_query.dart';
import '../../features/mechanics/presentation/cubit/find_mechanic_cubit.dart';
import '../../features/mechanics/presentation/cubit/mechanic_profile_cubit.dart';
import '../../features/mechanics/presentation/cubit/search_results_cubit.dart';
import '../../features/mechanics/presentation/pages/find_mechanic_page.dart';
import '../../features/mechanics/presentation/pages/mechanic_profile_page.dart';
import '../../features/mechanics/presentation/pages/search_results_page.dart';
import '../di/injection.dart';
import 'app_shell.dart';
import 'router_refresh.dart';

class AppRoutes {
  const AppRoutes._();

  static const String auth = '/auth';
  static const String garage = '/garage';
  static const String mechanics = '/mechanics';
  static const String mechanicResults = '/mechanics/results';

  /// F7 · Mechanic profile, e.g. `/mechanics/M01`.
  static String mechanicProfile(String id) =>
      '$mechanics/${Uri.encodeComponent(id)}';
  static const String account = '/account';
  static const String reminders = '/reminders';
}

class AppRouter {
  const AppRouter._();

  /// Builds the app's [GoRouter].
  ///
  /// Set [requireAuth] to `true` once the US-01 sign-up/login screens replace
  /// the placeholder at [AppRoutes.auth].
  static GoRouter create({
    required SessionCubit sessionCubit,
    bool requireAuth = false,
    String initialLocation = AppRoutes.garage,
    HealthBloc Function()? healthBlocFactory,
    FindMechanicCubit Function()? findMechanicCubitFactory,
    SearchResultsCubit Function(SearchQuery query)? searchResultsCubitFactory,
    MechanicProfileCubit Function(String mechanicId)?
    mechanicProfileCubitFactory,
  }) {
    final refresh = GoRouterRefreshStream(sessionCubit.stream);
    final createHealthBloc = healthBlocFactory ?? () => sl<HealthBloc>();
    final createFindMechanicCubit =
        findMechanicCubitFactory ?? () => sl<FindMechanicCubit>();
    final createSearchResultsCubit =
        searchResultsCubitFactory ??
        (query) => sl<SearchResultsCubit>(param1: query);
    final createMechanicProfileCubit =
        mechanicProfileCubitFactory ??
        (id) => sl<MechanicProfileCubit>(param1: id);

    return GoRouter(
      initialLocation: initialLocation,
      refreshListenable: refresh,
      redirect: (context, state) {
        if (!requireAuth) return null;
        final session = sessionCubit.state;
        if (session.status == SessionStatus.unknown) return null;

        final onAuthRoute = state.matchedLocation == AppRoutes.auth;
        if (!session.isAuthenticated && !onAuthRoute) {
          return AppRoutes.auth;
        }
        if (session.isAuthenticated && onAuthRoute) {
          return AppRoutes.garage;
        }
        return null;
      },
      routes: [
        GoRoute(
          path: AppRoutes.auth,
          builder: (context, state) => const _PlaceholderTabPage(
            title: 'Sign in',
            icon: Icons.lock_outline,
            subtitle: 'US-01 sign-up and login screens will live here.',
          ),
        ),
        StatefulShellRoute.indexedStack(
          builder: (context, state, navigationShell) =>
              AppShell(navigationShell: navigationShell),
          branches: [
            StatefulShellBranch(
              routes: [
                GoRoute(
                  path: AppRoutes.garage,
                  builder: (context, state) => BlocProvider<HealthBloc>(
                    create: (_) =>
                        createHealthBloc()..add(const HealthCheckRequested()),
                    child: const HomePage(),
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
                        return BlocProvider<SearchResultsCubit>(
                          create: (_) =>
                              createSearchResultsCubit(query)..search(query),
                          child: SearchResultsPage(
                            serviceLabel: params['label'] ?? 'Mechanics',
                            onBack: () => context.pop(),
                            onOpenMechanic: (id) =>
                                context.push(AppRoutes.mechanicProfile(id)),
                          ),
                        );
                      },
                    ),
                    // After 'results', so "results" is never read as an id.
                    GoRoute(
                      path: ':mechanicId',
                      builder: (context, state) {
                        final id = state.pathParameters['mechanicId']!;
                        return BlocProvider<MechanicProfileCubit>(
                          create: (_) => createMechanicProfileCubit(id)..load(),
                          child: MechanicProfilePage(
                            onBack: () => context.canPop()
                                ? context.pop()
                                : context.go(AppRoutes.mechanics),
                          ),
                        );
                      },
                    ),
                  ],
                ),
              ],
            ),
            StatefulShellBranch(
              routes: [
                GoRoute(
                  path: AppRoutes.account,
                  builder: (context, state) => const _PlaceholderTabPage(
                    title: 'Account',
                    icon: Icons.person_outline,
                    subtitle: 'Driver profile, comfort settings, and sign out will appear here.',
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

class _PlaceholderTabPage extends StatelessWidget {
  const _PlaceholderTabPage({
    required this.title,
    required this.icon,
    required this.subtitle,
  });

  final String title;
  final IconData icon;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(title)),
      body: AppEmptyState(icon: icon, title: title, subtitle: subtitle),
    );
  }
}
