import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../features/health/presentation/bloc/health_bloc.dart';
import '../../features/health/presentation/bloc/health_event.dart';
import '../../features/health/presentation/pages/home_page.dart';
import '../di/injection.dart';

class AppRoutes {
  const AppRoutes._();

  static const String home = '/';
}

class AppRouter {
  const AppRouter._();

  static Route<dynamic> onGenerateRoute(RouteSettings settings) {
    switch (settings.name) {
      case AppRoutes.home:
      default:
        return MaterialPageRoute<void>(
          settings: settings,
          builder: (_) => BlocProvider<HealthBloc>(
            create: (_) => sl<HealthBloc>()..add(const HealthCheckRequested()),
            child: const HomePage(),
          ),
        );
    }
  }
}
