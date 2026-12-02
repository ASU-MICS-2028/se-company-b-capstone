import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../core/session/session_cubit.dart';
import 'di/injection.dart';
import 'router/app_router.dart';
import 'theme/app_theme.dart';

class AutoCareApp extends StatefulWidget {
  const AutoCareApp({
    super.key,
    this.router,
    this.sessionCubit,
    this.themeMode = ThemeMode.system,
  });

  final GoRouter? router;
  final SessionCubit? sessionCubit;
  final ThemeMode themeMode;

  @override
  State<AutoCareApp> createState() => _AutoCareAppState();
}

class _AutoCareAppState extends State<AutoCareApp> {
  late final SessionCubit _sessionCubit;
  late final GoRouter _router;

  @override
  void initState() {
    super.initState();
    _sessionCubit = widget.sessionCubit ?? sl<SessionCubit>();
    _router = widget.router ?? AppRouter.create(sessionCubit: _sessionCubit);
  }

  @override
  void dispose() {
    if (widget.router == null) {
      _router.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return BlocProvider<SessionCubit>.value(
      value: _sessionCubit,
      child: MaterialApp.router(
        title: 'Nkenten AutoCare',
        theme: AppTheme.light(),
        darkTheme: AppTheme.dark(),
        themeMode: widget.themeMode,
        routerConfig: _router,
      ),
    );
  }
}
