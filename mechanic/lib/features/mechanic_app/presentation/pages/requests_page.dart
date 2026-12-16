import 'package:autocare_mobile/core/push/push_focus.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:url_launcher/url_launcher.dart';

import 'package:autocare_mobile/core/theme/app_tokens.dart';
import 'package:autocare_mobile/core/theme/app_typography.dart';
import 'package:autocare_mobile/core/widgets/app_button.dart';
import 'package:autocare_mobile/core/widgets/app_feedback.dart';
import 'package:autocare_mobile/core/widgets/app_illustration.dart';
import 'package:autocare_mobile/l10n/failure_messages.dart';
import 'package:autocare_mobile/l10n/l10n.dart';
import '../../domain/entities/job_request.dart';
import '../cubit/requests_cubit.dart';
import '../cubit/requests_state.dart';
import '../widgets/decline_sheet.dart';
import '../widgets/request_card.dart';

/// Opens the phone's dialer; false if it couldn't.
typedef PhoneDialer = Future<bool> Function(String phone);

Future<bool> _dialWithPhoneApp(String phone) async {
  try {
    return await launchUrl(Uri(scheme: 'tel', path: phone));
  } on Exception {
    return false;
  }
}

/// M4 · Requests, M4e · details, M5 · accepted, M6 · decline, M7 · none.
class RequestsPage extends StatefulWidget {
  const RequestsPage({
    super.key,
    required this.onOpenListing,
    this.now = DateTime.now,
    this.dial = _dialWithPhoneApp,
  });

  /// M7's button: go to My listing to update availability.
  final VoidCallback onOpenListing;
  final DateTime Function() now;
  final PhoneDialer dial;

  @override
  State<RequestsPage> createState() => _RequestsPageState();
}

class _RequestsPageState extends State<RequestsPage> {
  // Also check for new requests when the app comes back.
  late final AppLifecycleListener _lifecycle = AppLifecycleListener(
    onResume: () => context.read<RequestsCubit>().refresh(),
  );

  final _keys = <int, GlobalKey>{};

  @override
  void initState() {
    super.initState();
    _lifecycle; // start listening
    pushFocusRequest.addListener(_focusFromPush);
    _focusFromPush();
  }

  @override
  void dispose() {
    pushFocusRequest.removeListener(_focusFromPush);
    _lifecycle.dispose();
    super.dispose();
  }

  /// A tapped push: reload, open that request's details and scroll to it.
  Future<void> _focusFromPush() async {
    final id = pushFocusRequest.value;
    if (id == null) return;
    pushFocusRequest.value = null;
    final cubit = context.read<RequestsCubit>();
    await cubit.refresh();
    if (!mounted) return;
    cubit.showDetails(id);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final target = _keys[id]?.currentContext;
      if (target != null) Scrollable.ensureVisible(target, alignment: 0.1);
    });
  }

  void _showNotice(BuildContext context, RequestsNotice notice) {
    final l10n = context.l10n;
    final message = switch (notice.kind) {
      RequestsNoticeKind.accepted =>
        notice.driverName == null || notice.driverName!.isEmpty
            ? l10n.mrAcceptedNoticeNoName
            : l10n.mrAcceptedNotice(notice.driverName!),
      RequestsNoticeKind.declined => l10n.mrDeclinedNotice,
      RequestsNoticeKind.closed => l10n.mrClosedNotice,
      RequestsNoticeKind.cancelled => l10n.mrCancelledNotice,
      RequestsNoticeKind.paused => l10n.mrPausedNotice,
      RequestsNoticeKind.error =>
        notice.failure == null
            ? l10n.errorGeneric
            : failureMessage(l10n, notice.failure!),
    };
    showAppSnackbar(context, message);
  }

  Future<void> _decline(BuildContext context, JobRequest r) async {
    final cubit = context.read<RequestsCubit>();
    final choice = await showDeclineSheet(context);
    if (choice != null) await cubit.decline(r.id, choice.reason);
  }

  Future<void> _call(BuildContext context, JobRequest r) async {
    final l10n = context.l10n;
    final phone = r.driver?.phone;
    if (r.isDemo || phone == null) {
      // D-007: demo requests never call anyone.
      await showDialog<void>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          content: Text(l10n.mrDemoCall),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: Text(
                MaterialLocalizations.of(dialogContext).okButtonLabel,
              ),
            ),
          ],
        ),
      );
      return;
    }
    final messenger = ScaffoldMessenger.of(context);
    final opened = await widget.dial(phone);
    if (!opened && mounted) {
      messenger.showSnackBar(SnackBar(content: Text(l10n.mrCallFailed(phone))));
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Scaffold(
      backgroundColor: c.stage,
      body: BlocConsumer<RequestsCubit, RequestsState>(
        listenWhen: (a, b) => b.notice != null && a.notice != b.notice,
        listener: (context, state) => _showNotice(context, state.notice!),
        builder: (context, state) => switch (state.status) {
          RequestsStatus.loading => const SafeArea(
            child: AppLoadingIndicator(),
          ),
          RequestsStatus.failure => _LoadFailure(state: state),
          RequestsStatus.loaded => _Loaded(
            state: state,
            now: widget.now(),
            onOpenListing: widget.onOpenListing,
            onDecline: (r) => _decline(context, r),
            onCall: (r) => _call(context, r),
            keyFor: (id) => _keys.putIfAbsent(id, GlobalKey.new),
          ),
        },
      ),
    );
  }
}

class _Loaded extends StatelessWidget {
  const _Loaded({
    required this.state,
    required this.now,
    required this.onOpenListing,
    required this.onDecline,
    required this.onCall,
    required this.keyFor,
  });

  final GlobalKey Function(int id) keyFor;
  final RequestsState state;
  final DateTime now;
  final VoidCallback onOpenListing;
  final void Function(JobRequest) onDecline;
  final void Function(JobRequest) onCall;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final l10n = context.l10n;
    final cubit = context.read<RequestsCubit>();

    // Figma M4: 14 between the section label and cards, and between cards.
    const gap = AppSpacing.md + AppSpacing.xxs;

    Widget card(JobRequest r) => Padding(
      key: keyFor(r.id),
      padding: const EdgeInsets.only(bottom: gap),
      child: RequestCard(
        request: r,
        now: now,
        expanded: state.expanded.contains(r.id),
        busy: state.busyId == r.id,
        actionsEnabled: state.busyId == null,
        onToggleDetails: () => cubit.toggleDetails(r.id),
        onAccept: () => cubit.accept(r.id),
        onDecline: () => onDecline(r),
        onCall: () => onCall(r),
      ),
    );

    Widget section(String title) => Padding(
      padding: const EdgeInsets.only(bottom: gap),
      child: Text(title, style: AppTypography.overline(c.muted)),
    );

    final accepted = state.accepted;
    final pending = state.pending;

    return RefreshIndicator(
      onRefresh: cubit.refresh,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: EdgeInsets.fromLTRB(
          AppSpacing.xl,
          MediaQuery.paddingOf(context).top + AppSpacing.xl,
          AppSpacing.xl,
          AppSpacing.xxl,
        ),
        children: [
          Text(l10n.mrTitle, style: AppTypography.h1(c.ink)),
          const SizedBox(height: AppSpacing.xxs),
          Text(l10n.mrSubtitle, style: AppTypography.small(c.muted)),
          const SizedBox(height: gap),
          if (state.isEmpty)
            _Empty(onOpenListing: onOpenListing)
          else ...[
            if (accepted.isNotEmpty) ...[
              section(l10n.mrAcceptedHeader),
              for (final r in accepted) card(r),
            ],
            if (pending.isNotEmpty) ...[
              section(l10n.mrNewCount(pending.length)),
              for (final r in pending) card(r),
            ],
          ],
        ],
      ),
    );
  }
}

/// M7 · No requests: a card with the illustration, text and a way to My
/// listing (Figma `197:791`).
class _Empty extends StatelessWidget {
  const _Empty({required this.onOpenListing});

  final VoidCallback onOpenListing;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final l10n = context.l10n;
    return Container(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.base,
        22,
        AppSpacing.base,
        AppSpacing.lg,
      ),
      decoration: BoxDecoration(
        color: c.surface,
        borderRadius: BorderRadius.circular(AppRadii.banner),
        boxShadow: AppShadows.card,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Center(child: AppIllustrationView(AppIllustration.noRequests)),
          const SizedBox(height: AppSpacing.sm),
          Text(
            l10n.mrEmptyTitle,
            textAlign: TextAlign.center,
            style: AppTypography.h2(c.ink),
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            l10n.mrEmptyBody,
            textAlign: TextAlign.center,
            style: AppTypography.small(c.muted),
          ),
          const SizedBox(height: AppSpacing.sm),
          AppButton(
            label: l10n.mlUpdate,
            variant: AppButtonVariant.secondary,
            compact: true,
            onPressed: onOpenListing,
          ),
        ],
      ),
    );
  }
}

class _LoadFailure extends StatelessWidget {
  const _LoadFailure({required this.state});

  final RequestsState state;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final failure = state.loadFailure;
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.xl),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            AppErrorBanner(
              message: failure == null
                  ? l10n.errorGeneric
                  : failureMessage(l10n, failure),
              onRetry: () => context.read<RequestsCubit>().load(),
            ),
          ],
        ),
      ),
    );
  }
}
