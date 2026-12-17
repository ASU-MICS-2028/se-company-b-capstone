import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../core/push/push_focus.dart';
import '../../../../core/widgets/design_system.dart';
import '../../../../l10n/failure_messages.dart';
import '../../../../l10n/formatters.dart';
import '../../../../l10n/l10n.dart';
import '../../domain/entities/my_request.dart';
import '../../domain/mechanic_display.dart';
import '../cubit/my_requests_cubit.dart';
import '../cubit/my_requests_state.dart';
import '../widgets/contact_sheet.dart';

/// Opens the phone's dialer; false if it couldn't.
typedef PhoneDialer = Future<bool> Function(String phone);

Future<bool> _dialWithPhoneApp(String phone) async {
  try {
    return await launchUrl(Uri(scheme: 'tel', path: phone));
  } on Exception {
    return false;
  }
}

/// My requests (#216 follow-up): each request the driver sent and what the
/// garage answered. Opened from F12 and Account.
class MyRequestsPage extends StatefulWidget {
  const MyRequestsPage({
    super.key,
    required this.onFindMechanic,
    this.onBack,
    this.dial = _dialWithPhoneApp,
  });

  final VoidCallback onFindMechanic;
  final VoidCallback? onBack;
  final PhoneDialer dial;

  @override
  State<MyRequestsPage> createState() => _MyRequestsPageState();
}

class _MyRequestsPageState extends State<MyRequestsPage> {
  // Also check for answers when the app comes back.
  late final AppLifecycleListener _lifecycle = AppLifecycleListener(
    onResume: () => context.read<MyRequestsCubit>().load(),
  );

  final _keys = <int, GlobalKey>{};

  /// The request a tapped push is about: outlined and scrolled to.
  int? _focusId;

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

  Future<void> _focusFromPush() async {
    final id = pushFocusRequest.value;
    if (id == null) return;
    pushFocusRequest.value = null;
    setState(() => _focusId = id);
    await context.read<MyRequestsCubit>().load();
    if (!mounted) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final target = _keys[id]?.currentContext;
      if (target != null) Scrollable.ensureVisible(target, alignment: 0.1);
    });
  }

  Future<void> _cancel(MyRequest r) async {
    final l10n = context.l10n;
    final c = context.colors;
    final cubit = context.read<MyRequestsCubit>();
    final yes = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: c.surface,
        title: Text(l10n.myRequestsCancelTitle, style: AppTypography.h2(c.ink)),
        content: Text(
          l10n.myRequestsCancelBody(displayName(r.mechanicName)),
          style: AppTypography.small(c.muted),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(
              l10n.myRequestsKeep,
              style: AppTypography.label(c.accent),
            ),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(
              l10n.myRequestsCancel,
              style: AppTypography.label(c.overdue),
            ),
          ),
        ],
      ),
    );
    if (yes == true) await cubit.cancel(r.id);
  }

  Future<void> _call(MyRequest r) async {
    final phone = r.mechanicPhone;
    if (r.isDemo || phone == null) {
      // D-007: a demo garage only gets the demo sheet, never a number.
      return showContactSheet(context, name: r.mechanicName, isDemo: r.isDemo);
    }
    final messenger = ScaffoldMessenger.of(context);
    final failed = context.l10n.mrCallFailed(phone);
    if (!await widget.dial(phone)) {
      messenger.showSnackBar(SnackBar(content: Text(failed)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final l10n = context.l10n;
    return Scaffold(
      backgroundColor: c.stage,
      body: SafeArea(
        child: BlocConsumer<MyRequestsCubit, MyRequestsState>(
          listenWhen: (a, b) => b.notice != null && a.notice != b.notice,
          listener: (context, state) {
            final failure = state.notice!.failure;
            showAppSnackbar(
              context,
              failure == null
                  ? l10n.myRequestsCancelled
                  : failureMessage(l10n, failure),
            );
          },
          builder: (context, state) {
            final cubit = context.read<MyRequestsCubit>();
            return RefreshIndicator(
              color: c.accent,
              onRefresh: cubit.load,
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.all(AppSpacing.xl),
                children: [
                  Row(
                    children: [
                      Material(
                        color: c.surface,
                        shape: const CircleBorder(),
                        child: IconButton(
                          onPressed:
                              widget.onBack ??
                              () => Navigator.of(context).maybePop(),
                          tooltip: l10n.commonBack,
                          icon: Icon(Icons.chevron_left, color: c.ink),
                        ),
                      ),
                      const SizedBox(width: AppSpacing.md),
                      Expanded(
                        child: Semantics(
                          header: true,
                          child: Text(
                            l10n.myRequestsTitle,
                            style: AppTypography.h1(c.ink),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.base),
                  ...switch (state.status) {
                    MyRequestsStatus.loading => [
                      const SizedBox(height: AppSpacing.xxl),
                      const AppLoadingIndicator(),
                    ],
                    MyRequestsStatus.failure => [
                      AppErrorBanner(
                        message: failureMessage(l10n, state.loadFailure!),
                        onRetry: cubit.load,
                      ),
                    ],
                    MyRequestsStatus.loaded when state.requests.isEmpty => [
                      AppEmptyState(
                        icon: Icons.build_outlined,
                        title: l10n.myRequestsEmptyTitle,
                        subtitle: l10n.myRequestsEmptyBody,
                        action: AppButton(
                          label: l10n.myRequestsFind,
                          onPressed: widget.onFindMechanic,
                        ),
                      ),
                    ],
                    MyRequestsStatus.loaded => [
                      for (final r in state.requests) ...[
                        _RequestCard(
                          key: _keys.putIfAbsent(r.id, GlobalKey.new),
                          focused: r.id == _focusId,
                          request: r,
                          busy: state.busyId == r.id,
                          onCancel: () => _cancel(r),
                          onCall: () => _call(r),
                          onFindMechanic: widget.onFindMechanic,
                        ),
                        const SizedBox(height: AppSpacing.md),
                      ],
                    ],
                  },
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}

class _RequestCard extends StatelessWidget {
  const _RequestCard({
    super.key,
    this.focused = false,
    required this.request,
    required this.busy,
    required this.onCancel,
    required this.onCall,
    required this.onFindMechanic,
  });

  final MyRequest request;
  final bool focused;
  final bool busy;
  final VoidCallback onCancel;
  final VoidCallback onCall;
  final VoidCallback onFindMechanic;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final l10n = context.l10n;
    final r = request;
    final name = displayName(r.mechanicName);
    final (tag, label) = switch (r.status) {
      MyRequestStatus.pending => (
        AppTagKind.pending,
        l10n.requestStatusPending,
      ),
      MyRequestStatus.accepted => (
        AppTagKind.assessed,
        l10n.requestStatusAccepted,
      ),
      MyRequestStatus.declined => (
        AppTagKind.unavailable,
        l10n.requestStatusDeclined,
      ),
      MyRequestStatus.cancelled => (
        AppTagKind.selfReported,
        l10n.requestStatusCancelled,
      ),
    };
    final next = switch (r.status) {
      MyRequestStatus.pending => l10n.myRequestsPendingBody(name),
      MyRequestStatus.accepted => l10n.myRequestsAcceptedBody(name),
      MyRequestStatus.declined => l10n.myRequestsDeclinedBody,
      MyRequestStatus.cancelled => null,
    };
    return Container(
      padding: const EdgeInsets.all(AppSpacing.base),
      decoration: BoxDecoration(
        color: c.surface,
        borderRadius: BorderRadius.circular(AppRadii.banner),
        border: focused ? Border.all(color: c.accent, width: 2) : null,
        boxShadow: AppShadows.card,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(child: Text(name, style: AppTypography.label(c.ink))),
              const SizedBox(width: AppSpacing.sm),
              AppTag(kind: tag, label: label),
            ],
          ),
          if (r.isDemo) ...[
            const SizedBox(height: 6),
            const AppTag(kind: AppTagKind.demo),
          ],
          const SizedBox(height: 6),
          Text(
            l10n.myRequestsSent(
              r.title,
              formatShortDate(Localizations.localeOf(context), r.createdAt),
            ),
            style: AppTypography.small(c.muted),
          ),
          if (next != null) ...[
            const SizedBox(height: AppSpacing.sm),
            Text(next, style: AppTypography.small(c.ink)),
          ],
          if (r.status == MyRequestStatus.pending) ...[
            const SizedBox(height: AppSpacing.md),
            AppButton(
              label: l10n.myRequestsCancel,
              variant: AppButtonVariant.secondary,
              compact: true,
              isLoading: busy,
              onPressed: busy ? null : onCancel,
            ),
          ],
          if (r.status == MyRequestStatus.accepted &&
              (r.isDemo || r.mechanicPhone != null)) ...[
            const SizedBox(height: AppSpacing.md),
            AppButton(
              label: l10n.mechCallGarage,
              icon: Icons.call_outlined,
              compact: true,
              onPressed: onCall,
            ),
          ],
          if (r.status == MyRequestStatus.declined) ...[
            const SizedBox(height: AppSpacing.md),
            AppButton(
              label: l10n.myRequestsFind,
              variant: AppButtonVariant.secondary,
              compact: true,
              onPressed: onFindMechanic,
            ),
          ],
        ],
      ),
    );
  }
}
