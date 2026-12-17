import 'dart:async';

import 'package:autocare_mobile/core/widgets/app_feedback.dart';
import 'package:autocare_mobile/core/widgets/app_haptics.dart';
import 'package:autocare_mobile/core/widgets/floating_tabs.dart';
import 'package:autocare_mobile/l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../features/mechanic_app/presentation/cubit/requests_cubit.dart';
import '../features/mechanic_app/presentation/cubit/requests_state.dart';

/// The mechanic's tabs (Figma sheet M, "Floating tabs", e.g. `197:614`):
/// Requests, My listing. With only two tabs, both always show their label.
///
/// There is no push yet, so while the app is in the foreground it checks for
/// new requests every [pollEvery] and when it comes back; the Requests tab
/// shows how many are pending, and a new one is announced on either tab.
class MechanicShell extends StatefulWidget {
  const MechanicShell({
    super.key,
    required this.navigationShell,
    this.pollEvery = const Duration(seconds: 30),
  });

  final StatefulNavigationShell navigationShell;
  final Duration pollEvery;

  @override
  State<MechanicShell> createState() => _MechanicShellState();
}

class _MechanicShellState extends State<MechanicShell> {
  Timer? _timer;
  late final AppLifecycleListener _lifecycle;

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(
      onStateChange: (state) {
        switch (state) {
          case AppLifecycleState.resumed:
            _check();
            _startPolling();
          case AppLifecycleState.hidden ||
              AppLifecycleState.paused ||
              AppLifecycleState.detached:
            _stopPolling();
          case AppLifecycleState.inactive:
            break;
        }
      },
    );
    _startPolling();
  }

  // ponytail: polling every 30 s in the foreground; push (Firebase) later.
  void _startPolling() {
    _timer?.cancel();
    _timer = Timer.periodic(widget.pollEvery, (_) => _check());
  }

  void _stopPolling() {
    _timer?.cancel();
    _timer = null;
  }

  void _check() => context.read<RequestsCubit>().refresh(quiet: true);

  @override
  void dispose() {
    // Signing out leaves the tabs, so this also stops polling then.
    _stopPolling();
    _lifecycle.dispose();
    super.dispose();
  }

  void _announce(BuildContext context, RequestsState state) {
    final l10n = context.l10n;
    final r = state.arrival!.request;
    AppHaptics.tap();
    showAppSnackbar(
      context,
      l10n.mrNewRequestBanner(r.title, r.neighbourhood),
      actionLabel: l10n.mrNewRequestView,
      onAction: () => widget.navigationShell.goBranch(0),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return BlocConsumer<RequestsCubit, RequestsState>(
      listenWhen: (a, b) => b.arrival != null && a.arrival != b.arrival,
      listener: _announce,
      buildWhen: (a, b) => a.pending.length != b.pending.length,
      builder: (context, state) {
        final pending = state.pending.length;
        return FloatingTabsScaffold(
          navigationShell: widget.navigationShell,
          iconSize: 20,
          labelsWhenInactive: true,
          items: [
            (icon: Icons.build_outlined, label: l10n.mrNavRequests),
            (icon: Icons.person_outline, label: l10n.mrNavListing),
          ],
          badges: {
            0: (
              count: pending,
              semanticsLabel: l10n.mrNavRequestsBadge(pending),
            ),
          },
        );
      },
    );
  }
}
