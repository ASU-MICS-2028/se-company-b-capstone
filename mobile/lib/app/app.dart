import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../core/comfort/comfort_cubit.dart';
import '../core/comfort/comfort_state.dart';
import '../core/comfort/comfort_storage.dart';
import '../core/network/network_info.dart';
import '../core/session/session_cubit.dart';
import '../core/session/session_state.dart';
import '../core/sync/local_sync_database.dart';
import '../core/sync/sync_cubit.dart';
import '../core/sync/sync_queue_service.dart';
import '../features/splash/presentation/widgets/splash_intro.dart';
import '../l10n/l10n.dart';
import 'di/injection.dart';
import 'router/app_router.dart';
import 'theme/app_theme.dart';

class AutoCareApp extends StatefulWidget {
  const AutoCareApp({
    super.key,
    this.router,
    this.sessionCubit,
    this.comfortCubit,
    this.syncCubit,
    this.themeMode,
    this.showIntro = false,
    this.onGenerateTitle,
  });

  final GoRouter? router;
  final SessionCubit? sessionCubit;
  final ComfortCubit? comfortCubit;
  final SyncCubit? syncCubit;
  final ThemeMode? themeMode;

  /// Plays the animated launch intro over the first screen (#130).
  /// `main()` turns it on; tests leave it off.
  final bool showIntro;

  /// The app's title in the task switcher. Defaults to "Nkenten AutoCare";
  /// the mechanic app (`mechanic/`) passes its own.
  final String Function(BuildContext context)? onGenerateTitle;

  @override
  State<AutoCareApp> createState() => _AutoCareAppState();
}

class _AutoCareAppState extends State<AutoCareApp> with WidgetsBindingObserver {
  late final SessionCubit _sessionCubit;
  late final ComfortCubit _comfortCubit;
  late final bool _ownsComfortCubit;
  late final SyncCubit _syncCubit;
  late final bool _ownsSyncCubit;
  late final GoRouter _router;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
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
    if (widget.syncCubit != null) {
      _syncCubit = widget.syncCubit!;
      _ownsSyncCubit = false;
    } else if (sl.isRegistered<SyncCubit>()) {
      _syncCubit = sl<SyncCubit>();
      _ownsSyncCubit = false;
    } else {
      final fallbackService = SyncQueueService(
        store: InMemoryLocalSyncStore(),
        networkInfo: _OfflineFallbackNetworkInfo(),
        startConnectivityListener: false,
      );
      _syncCubit = SyncCubit(fallbackService);
      _ownsSyncCubit = true;
    }
    _router = widget.router ?? AppRouter.create(sessionCubit: _sessionCubit);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _syncCubit.onAppResumed();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    if (widget.router == null) {
      _router.dispose();
    }
    if (_ownsComfortCubit) {
      _comfortCubit.close();
    }
    if (_ownsSyncCubit) {
      _syncCubit.close();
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
              : TextScaler.linear(
                  math.max(systemScale, comfort.textScaleFactor),
                ))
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
        BlocProvider<SyncCubit>.value(value: _syncCubit),
      ],
      child: BlocBuilder<ComfortCubit, ComfortState>(
        builder: (context, comfort) {
          return MaterialApp.router(
            onGenerateTitle:
                widget.onGenerateTitle ?? (context) => context.l10n.appTitle,
            localizationsDelegates: const [
              AppLocalizations.delegate,
              GlobalMaterialLocalizations.delegate,
              GlobalWidgetsLocalizations.delegate,
              GlobalCupertinoLocalizations.delegate,
            ],
            supportedLocales: kSupportedLocales,
            locale: comfort.language.locale,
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

class _OfflineFallbackNetworkInfo implements NetworkInfo {
  @override
  Future<bool> get isConnected async => false;

  @override
  Stream<bool> get onStatusChanged => const Stream<bool>.empty();
}
