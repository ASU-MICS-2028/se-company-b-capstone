import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../core/session/session_cubit.dart';
import '../../core/session/session_state.dart';
import '../../core/widgets/app_feedback.dart';
import '../../features/health/presentation/bloc/health_bloc.dart';
import '../../features/health/presentation/bloc/health_event.dart';
import '../../features/health/presentation/pages/home_page.dart';
import '../di/injection.dart';
import 'app_shell.dart';
import 'router_refresh.dart';

class AppRoutes {
  const AppRoutes._();

  static const String auth = '/auth';
  static const String garage = '/garage';
  static const String mechanics = '/mechanics';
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
  }) {
    final refresh = GoRouterRefreshStream(sessionCubit.stream);
    final createHealthBloc = healthBlocFactory ?? () => sl<HealthBloc>();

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
                  builder: (context, state) => const _PlaceholderTabPage(
                    title: 'Mechanics',
                    icon: Icons.build_outlined,
                    subtitle:
                        'Assessed mechanic search (US-08 to US-11) will appear here.',
                  ),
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
                    subtitle:
                        'Driver profile, comfort settings, and sign out will appear here.',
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
