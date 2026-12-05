import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../core/session/session_cubit.dart';
import '../../core/session/session_state.dart';
import '../../core/widgets/app_feedback.dart';
import '../../features/auth/presentation/bloc/auth_bloc.dart';
import '../../features/auth/presentation/cubit/account_cubit.dart';
import '../../features/auth/presentation/pages/account_created_page.dart';
import '../../features/auth/presentation/pages/account_page.dart';
import '../../features/auth/presentation/pages/login_page.dart';
import '../../features/auth/presentation/pages/signup_page.dart';
import '../../features/auth/presentation/pages/welcome_page.dart';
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
  static const String garage = '/garage';
  static const String addVehicle = '/vehicles/add';
  static const String vehicleDetail = '/vehicles/:id';
  static const String mechanics = '/mechanics';
  static const String account = '/account';
  static const String reminders = '/reminders';
}

class AppRouter {
  const AppRouter._();

  static GoRouter create({
    required SessionCubit sessionCubit,
    bool requireAuth = true,
    String initialLocation = AppRoutes.garage,
    AuthBloc Function()? authBlocFactory,
    AccountCubit Function()? accountCubitFactory,
    GarageCubit Function()? garageCubitFactory,
    VehicleDetailCubit Function()? vehicleDetailCubitFactory,
    AddVehicleBloc Function()? addVehicleBlocFactory,
  }) {
    final refresh = GoRouterRefreshStream(sessionCubit.stream);
    final createAuthBloc = authBlocFactory ?? () => sl<AuthBloc>();
    final createAccountCubit = accountCubitFactory ?? () => sl<AccountCubit>();
    final createGarageCubit = garageCubitFactory ?? () => sl<GarageCubit>();
    final createVehicleDetailCubit =
        vehicleDetailCubitFactory ?? () => sl<VehicleDetailCubit>();
    final createAddVehicleBloc =
        addVehicleBlocFactory ?? () => sl<AddVehicleBloc>();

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
            location == AppRoutes.signup;

        if (!session.isAuthenticated) {
          return isPublicAuthRoute ? null : AppRoutes.auth;
        }

        if (session.justRegistered) {
          return location == AppRoutes.accountCreated
              ? null
              : AppRoutes.accountCreated;
        }

        if (isPublicAuthRoute || location == AppRoutes.accountCreated) {
          return AppRoutes.garage;
        }

        return null;
      },
      routes: [
        GoRoute(
          path: AppRoutes.auth,
          builder: (context, state) => const WelcomePage(),
        ),
        GoRoute(
          path: AppRoutes.login,
          builder: (context, state) => BlocProvider<AuthBloc>(
            create: (_) => createAuthBloc(),
            child: const LoginPage(),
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
          path: AppRoutes.accountCreated,
          builder: (context, state) => const AccountCreatedPage(),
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
          path: AppRoutes.vehicleDetail,
          builder: (context, state) {
            final id = int.tryParse(state.pathParameters['id'] ?? '') ?? 0;
            return BlocProvider<VehicleDetailCubit>(
              create: (_) => createVehicleDetailCubit()..loadVehicle(id),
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
                    child: const GaragePage(),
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
                  builder: (context, state) => BlocProvider<AccountCubit>(
                    create: (_) => createAccountCubit()..loadProfile(),
                    child: const AccountPage(),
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
