import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/widgets/design_system.dart';
import '../../../../l10n/l10n.dart';
import '../../../vehicles/presentation/widgets/vehicle_artwork.dart';
import '../../domain/entities/my_request.dart';
import '../../domain/mechanic_display.dart';
import '../cubit/my_requests_cubit.dart';
import '../cubit/my_requests_state.dart';

/// How long an answer stays on the Garage, so the driver sees it.
const _answeredShownFor = Duration(days: 2);

/// The request to show on the Garage: the newest pending one, else the newest
/// recent answer. Null hides the card. Cancelled requests never show.
MyRequest? activeRequest(List<MyRequest> requests, DateTime now) {
  for (final r in requests) {
    if (r.status == MyRequestStatus.pending) return r;
  }
  for (final r in requests) {
    final answered =
        r.status == MyRequestStatus.accepted ||
        r.status == MyRequestStatus.declined;
    final since = now.difference(r.respondedAt ?? r.createdAt);
    if (answered && since < _answeredShownFor) return r;
  }
  return null;
}

/// Garage (B2/B1): the driver's open service request, under the cars. Shows
/// only while one is waiting or was just answered; tap opens My requests.
class ActiveRequestCard extends StatefulWidget {
  const ActiveRequestCard({super.key, required this.onOpen, this.now});

  final Future<void> Function() onOpen;
  final DateTime Function()? now;

  @override
  State<ActiveRequestCard> createState() => _ActiveRequestCardState();
}

class _ActiveRequestCardState extends State<ActiveRequestCard> {
  late final AppLifecycleListener _lifecycle = AppLifecycleListener(
    onResume: () => context.read<MyRequestsCubit>().load(),
  );

  @override
  void initState() {
    super.initState();
    _lifecycle; // start listening
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  Future<void> _open() async {
    final cubit = context.read<MyRequestsCubit>();
    await widget.onOpen();
    if (mounted) await cubit.load();
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<MyRequestsCubit, MyRequestsState>(
      builder: (context, state) {
        final now = (widget.now ?? DateTime.now)();
        final r = activeRequest(state.requests, now);
        if (r == null) return const SizedBox.shrink();
        final pendingCount = state.requests
            .where((x) => x.status == MyRequestStatus.pending)
            .length;
        return Padding(
          padding: const EdgeInsets.only(top: AppSpacing.xl),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Semantics(
                header: true,
                child: Text(
                  context.l10n.garageRequestSection,
                  style: AppTypography.overline(context.colors.muted),
                ),
              ),
              const SizedBox(height: AppSpacing.xxs),
              Text(
                context.l10n.garageRequestSectionBody,
                style: AppTypography.small(context.colors.muted),
              ),
              const SizedBox(height: AppSpacing.md),
              _Card(
                request: r,
                more: r.status == MyRequestStatus.pending
                    ? pendingCount - 1
                    : 0,
                onTap: _open,
              ),
            ],
          ),
        );
      },
    );
  }
}

class _Card extends StatelessWidget {
  const _Card({required this.request, required this.more, required this.onTap});

  final MyRequest request;
  final int more;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final l10n = context.l10n;
    final name = displayName(request.mechanicName);
    final (tag, tagLabel, bg, fg, icon, body) = switch (request.status) {
      MyRequestStatus.accepted => (
        AppTagKind.assessed,
        l10n.requestStatusAccepted,
        c.okTint,
        c.ok,
        Icons.call_outlined,
        l10n.myRequestsAcceptedBody(name),
      ),
      MyRequestStatus.declined => (
        AppTagKind.unavailable,
        l10n.requestStatusDeclined,
        c.overdueTint,
        c.overdue,
        Icons.close_rounded,
        l10n.myRequestsDeclinedBody,
      ),
      _ => (
        AppTagKind.pending,
        l10n.requestStatusPending,
        c.warnTint,
        c.warn,
        Icons.schedule,
        l10n.myRequestsPendingBody(name),
      ),
    };

    return Semantics(
      button: true,
      label: '${l10n.myRequestsTitle}. ${request.title}. $tagLabel. $body',
      excludeSemantics: true,
      child: Container(
        decoration: BoxDecoration(
          color: c.surface,
          borderRadius: BorderRadius.circular(AppRadii.banner),
          boxShadow: AppShadows.card,
        ),
        clipBehavior: Clip.antiAlias,
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.md),
              child: Row(
                children: [
                  StatusSymbolCircle(
                    backgroundColor: bg,
                    foregroundColor: fg,
                    icon: icon,
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(request.title, style: AppTypography.label(c.ink)),
                        const SizedBox(height: 2),
                        Text(body, style: AppTypography.small(c.muted)),
                        const SizedBox(height: 6),
                        Wrap(
                          spacing: AppSpacing.sm,
                          runSpacing: 4,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            AppTag(kind: tag, label: tagLabel),
                            if (request.isDemo)
                              const AppTag(kind: AppTagKind.demo),
                            if (more > 0)
                              Text(
                                l10n.garageRequestsMore(more),
                                style: AppTypography.small(c.muted),
                              ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  Icon(Icons.chevron_right_rounded, color: c.muted),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
