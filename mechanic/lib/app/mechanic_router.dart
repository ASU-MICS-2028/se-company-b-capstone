import 'package:autocare_mobile/app/di/injection.dart';
import 'package:autocare_mobile/app/router/router_refresh.dart';
import 'package:autocare_mobile/core/session/session_cubit.dart';
import 'package:autocare_mobile/core/session/session_state.dart';
import 'package:autocare_mobile/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:autocare_mobile/features/auth/presentation/pages/login_page.dart';
import 'package:autocare_mobile/features/auth/presentation/pages/wrong_app_page.dart';
import 'package:autocare_mobile/l10n/l10n.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../features/mechanic_app/presentation/cubit/my_listing_cubit.dart';
import '../features/mechanic_app/presentation/cubit/requests_cubit.dart';
import '../features/mechanic_app/presentation/pages/invite_code_page.dart';
import '../features/mechanic_app/presentation/pages/my_listing_page.dart';
import '../features/mechanic_app/presentation/pages/requests_page.dart';
import 'mechanic_shell.dart';

class MechanicRoutes {
  const MechanicRoutes._();

  /// Log in with the password set on M0.
  static const String login = '/login';

  /// M0 · Type the code Nkenten texted you and set a password (D-015).
  static const String invite = '/invite';

  /// M4–M7 · Job requests.
  static const String requests = '/requests';

  /// M1–M3 · My listing: where a mechanic lands after log-in (Figma note
  /// "Log-in routing").
  static const String listing = '/listing';

  /// A driver signed in here: their screens are in the AutoCare app.
  static const String driverApp = '/use-driver-app';
}

class MechanicRouter {
  const MechanicRouter._();

  static GoRouter create({
    required SessionCubit sessionCubit,
    String initialLocation = MechanicRoutes.listing,
    AuthBloc Function()? authBlocFactory,
    MyListingCubit Function()? myListingCubitFactory,
    RequestsCubit Function()? requestsCubitFactory,
  }) {
    final refresh = GoRouterRefreshStream(sessionCubit.stream);
    final createAuthBloc = authBlocFactory ?? () => sl<AuthBloc>();
    final createMyListingCubit =
        myListingCubitFactory ?? () => sl<MyListingCubit>();
    final createRequestsCubit =
        requestsCubitFactory ?? () => sl<RequestsCubit>();

    return GoRouter(
      initialLocation: initialLocation,
      refreshListenable: refresh,
      redirect: (context, state) {
        final session = sessionCubit.state;
        if (session.status == SessionStatus.unknown) return null;
        final location = state.matchedLocation;

        if (!session.isAuthenticated) {
          return location == MechanicRoutes.login ||
                  location == MechanicRoutes.invite
              ? null
              : MechanicRoutes.login;
        }
        // Drivers have their own app. The server checks the role anyway.
        if (!session.isMechanic) {
          return location == MechanicRoutes.driverApp
              ? null
              : MechanicRoutes.driverApp;
        }
        if (location == MechanicRoutes.login ||
            location == MechanicRoutes.invite ||
            location == MechanicRoutes.driverApp) {
          return MechanicRoutes.listing;
        }
        return null;
      },
      routes: [
        GoRoute(
          path: MechanicRoutes.login,
          builder: (context, state) => BlocProvider<AuthBloc>(
            create: (_) => createAuthBloc(),
            child: LoginPage(
              forMechanics: true,
              onOpenInvite: () => context.push(MechanicRoutes.invite),
            ),
          ),
        ),
        GoRoute(
          path: MechanicRoutes.invite,
          builder: (context, state) => BlocProvider<AuthBloc>(
            create: (_) => createAuthBloc(),
            child: const InviteCodePage(),
          ),
        ),
        GoRoute(
          path: MechanicRoutes.driverApp,
          builder: (context, state) => WrongAppPage(
            title: context.l10n.wrongAppDriverTitle,
            body: context.l10n.wrongAppDriverBody,
            onLogOut: sessionCubit.signedOut,
          ),
        ),
        // The mechanic's two tabs (Figma sheet M): Requests, My listing.
        // The requests live above the tabs, so the tab bar can badge them and
        // a new one is announced on either tab.
        StatefulShellRoute.indexedStack(
          builder: (context, state, navigationShell) =>
              BlocProvider<RequestsCubit>(
                create: (_) => createRequestsCubit()..load(),
                lazy: false,
                child: MechanicShell(navigationShell: navigationShell),
              ),
          branches: [
            StatefulShellBranch(
              routes: [
                GoRoute(
                  path: MechanicRoutes.requests,
                  builder: (context, state) => RequestsPage(
                    onOpenListing: () => context.go(MechanicRoutes.listing),
                  ),
                ),
              ],
            ),
            StatefulShellBranch(
              routes: [
                GoRoute(
                  path: MechanicRoutes.listing,
                  builder: (context, state) => BlocProvider<MyListingCubit>(
                    create: (_) => createMyListingCubit()..load(),
                    child: MyListingPage(onLogOut: sessionCubit.signedOut),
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
