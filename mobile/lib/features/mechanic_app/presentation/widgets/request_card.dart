import 'package:flutter/material.dart';

import '../../../../core/theme/app_tokens.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../l10n/l10n.dart';
import '../../domain/entities/job_request.dart';
import 'request_text.dart';

/// One request on M4 / M4e / M5: the job, where and how long ago, details that
/// expand, and Decline / Accept (pending) or Call driver (accepted).
class RequestCard extends StatelessWidget {
  const RequestCard({
    super.key,
    required this.request,
    required this.now,
    required this.expanded,
    required this.busy,
    required this.actionsEnabled,
    required this.onToggleDetails,
    required this.onAccept,
    required this.onDecline,
    required this.onCall,
  });

  final JobRequest request;
  final DateTime now;
  final bool expanded;

  /// This request is being accepted or declined.
  final bool busy;

  /// False while any request is being answered.
  final bool actionsEnabled;
  final VoidCallback onToggleDetails;
  final VoidCallback onAccept;
  final VoidCallback onDecline;
  final VoidCallback onCall;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final l10n = context.l10n;
    final r = request;
    final accepted = r.status == RequestStatus.accepted;
    final driver = r.driver;

    return Container(
      padding: const EdgeInsets.all(AppSpacing.base),
      decoration: BoxDecoration(
        color: c.surface,
        borderRadius: BorderRadius.circular(AppRadii.lg),
        boxShadow: AppShadows.card,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: accepted ? c.okTint : c.card,
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  accepted ? Icons.check : Icons.build_outlined,
                  size: 20,
                  color: accepted ? c.ok : c.ink,
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(r.title, style: AppTypography.label(c.ink)),
                    const SizedBox(height: AppSpacing.xxs),
                    Text(
                      requestPlaceLine(l10n, r),
                      style: AppTypography.caption(c.muted),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Text(
                requestAge(l10n, r.respondedAt ?? r.createdAt, now),
                style: AppTypography.caption(c.muted),
              ),
            ],
          ),
          if (expanded) ...[
            const SizedBox(height: AppSpacing.md),
            Divider(height: 1, color: c.line),
            const SizedBox(height: AppSpacing.md),
            if (accepted && driver != null)
              _Line(
                driver.phone == null
                    ? l10n.mrDriverNoPhone(driver.name)
                    : l10n.mrDriver(driver.name, driver.phone!),
              ),
            if (r.vehicle != null) _Line(l10n.mrCar(r.vehicle!)),
            if (r.note != null) _Line(l10n.mrNote(r.note!)),
            if (!accepted)
              Text(
                l10n.mrNumberAfterAccept,
                style: AppTypography.small(c.muted),
              ),
          ],
          const SizedBox(height: AppSpacing.sm),
          InkWell(
            onTap: onToggleDetails,
            borderRadius: BorderRadius.circular(AppRadii.sm),
            child: ConstrainedBox(
              // NFR-04: a 44 dp touch target for the Details toggle.
              constraints: const BoxConstraints(minHeight: 44),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      expanded ? l10n.mrHideDetails : l10n.mrDetails,
                      style: AppTypography.small(c.accent),
                    ),
                  ),
                  Icon(
                    expanded ? Icons.expand_less : Icons.expand_more,
                    color: c.ink,
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          if (accepted)
            AppButton(
              label: l10n.mrCallDriver,
              icon: Icons.call_outlined,
              onPressed: onCall,
            )
          else
            Row(
              children: [
                Expanded(
                  child: AppButton(
                    label: l10n.mrDecline,
                    variant: AppButtonVariant.secondary,
                    onPressed: actionsEnabled ? onDecline : null,
                  ),
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: AppButton(
                    label: l10n.mrAccept,
                    isLoading: busy,
                    onPressed: actionsEnabled ? onAccept : null,
                  ),
                ),
              ],
            ),
        ],
      ),
    );
  }
}

class _Line extends StatelessWidget {
  const _Line(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: AppSpacing.sm),
    child: Text(text, style: AppTypography.body(context.colors.ink)),
  );
}
