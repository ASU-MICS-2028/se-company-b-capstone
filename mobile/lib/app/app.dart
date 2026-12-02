import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../core/comfort/comfort_cubit.dart';
import '../core/comfort/comfort_state.dart';
import '../core/comfort/comfort_storage.dart';
import '../core/session/session_cubit.dart';
import 'di/injection.dart';
import 'router/app_router.dart';
import 'theme/app_theme.dart';

class AutoCareApp extends StatefulWidget {
  const AutoCareApp({
    super.key,
    this.router,
    this.sessionCubit,
    this.comfortCubit,
    this.themeMode,
  });

  final GoRouter? router;
  final SessionCubit? sessionCubit;
  final ComfortCubit? comfortCubit;
  final ThemeMode? themeMode;

  @override
  State<AutoCareApp> createState() => _AutoCareAppState();
}

class _AutoCareAppState extends State<AutoCareApp> {
  late final SessionCubit _sessionCubit;
  late final ComfortCubit _comfortCubit;
  late final bool _ownsComfortCubit;
  late final GoRouter _router;

  @override
  void initState() {
    super.initState();
    _sessionCubit = widget.sessionCubit ?? sl<SessionCubit>();
    if (widget.comfortCubit != null) {
      _comfortCubit = widget.comfortCubit!;
      _ownsComfortCubit = false;
    } else if (sl.isRegistered<ComfortCubit>()) {
      _comfortCubit = sl<ComfortCubit>();
      _ownsComfortCubit = false;
    } else {
      _comfortCubit = ComfortCubit(InMemoryComfortStorage());
      _ownsComfortCubit = true;
    }
    _router = widget.router ?? AppRouter.create(sessionCubit: _sessionCubit);
  }

  @override
  void dispose() {
    if (widget.router == null) {
      _router.dispose();
    }
    if (_ownsComfortCubit) {
      _comfortCubit.close();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(
      providers: [
        BlocProvider<SessionCubit>.value(value: _sessionCubit),
        BlocProvider<ComfortCubit>.value(value: _comfortCubit),
      ],
      child: BlocBuilder<ComfortCubit, ComfortState>(
        builder: (context, comfort) {
          return MaterialApp.router(
            title: 'Nkenten AutoCare',
            debugShowCheckedModeBanner: false,
            theme: AppTheme.light(highContrast: comfort.highContrast),
            darkTheme: AppTheme.dark(highContrast: comfort.highContrast),
            themeMode: widget.themeMode ?? comfort.themeMode,
            routerConfig: _router,
            builder: (context, child) {
              if (child == null) return const SizedBox.shrink();
              final mediaQuery = MediaQuery.of(context);
              return MediaQuery(
                data: comfort.largerText
                    ? mediaQuery.copyWith(
                        textScaler: TextScaler.linear(comfort.textScaleFactor),
                      )
                    : mediaQuery,
                child: child,
              );
            },
          );
        },
      ),
    );
  }
}
