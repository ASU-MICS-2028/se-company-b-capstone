import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../core/comfort/comfort_cubit.dart';
import '../core/comfort/comfort_state.dart';
import '../core/comfort/comfort_storage.dart';
import '../core/session/session_cubit.dart';
import '../core/session/session_state.dart';
import '../features/splash/presentation/widgets/splash_intro.dart';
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
    this.showIntro = false,
  });

  final GoRouter? router;
  final SessionCubit? sessionCubit;
  final ComfortCubit? comfortCubit;
  final ThemeMode? themeMode;

  /// Plays the animated launch intro over the first screen (#130).
  /// `main()` turns it on; tests leave it off.
  final bool showIntro;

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

  Widget _buildAppBody(
    BuildContext context,
    Widget? child,
    ComfortState comfort,
  ) {
    final content = child ?? const SizedBox.shrink();
    final withIntro = widget.showIntro
        ? SplashIntro(
            isReady: () => _sessionCubit.state.status != SessionStatus.unknown,
            readyChanges: _sessionCubit.stream,
            child: content,
          )
        : content;

    final mediaQuery = MediaQuery.of(context);
    final systemScale = mediaQuery.textScaler.scale(1.0);
    final effectiveScaler = comfort.largerText
        ? (systemScale >= comfort.textScaleFactor
            ? mediaQuery.textScaler
            : TextScaler.linear(math.max(systemScale, comfort.textScaleFactor)))
        : mediaQuery.textScaler;

    final updatedMediaQuery = mediaQuery.copyWith(
      textScaler: effectiveScaler,
      disableAnimations: comfort.reduceMotion || mediaQuery.disableAnimations,
    );

    return MediaQuery(data: updatedMediaQuery, child: withIntro);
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
            title: 'AutoCare',
            debugShowCheckedModeBanner: false,
            theme: AppTheme.light(highContrast: comfort.highContrast),
            darkTheme: AppTheme.dark(highContrast: comfort.highContrast),
            themeMode: widget.themeMode ?? comfort.themeMode,
            routerConfig: _router,
            builder: (context, child) => _buildAppBody(context, child, comfort),
          );
        },
      ),
    );
  }
}
