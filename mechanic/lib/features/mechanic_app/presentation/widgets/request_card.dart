import 'package:flutter/material.dart';

import 'package:autocare_mobile/core/theme/app_tokens.dart';
import 'package:autocare_mobile/core/theme/app_typography.dart';
import 'package:autocare_mobile/core/widgets/app_button.dart';
import 'package:autocare_mobile/l10n/l10n.dart';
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

    // Figma `197:630` (Request card): 16 × 14 padding, radius 18, 12 between
    // the header, details, Details toggle and buttons.
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.base,
        vertical: 14,
      ),
      decoration: BoxDecoration(
        color: c.surface,
        borderRadius: BorderRadius.circular(AppRadii.banner),
        boxShadow: AppShadows.card,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: accepted ? c.okTint : c.stage,
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  accepted ? Icons.check : Icons.build_outlined,
                  size: 18,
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
              const SizedBox(width: AppSpacing.md),
              Text(
                requestAge(l10n, r.respondedAt ?? r.createdAt, now),
                style: AppTypography.caption(c.accent),
              ),
            ],
          ),
          if (expanded) ...[
            const SizedBox(height: AppSpacing.md),
            Divider(height: 1, color: c.line),
            const SizedBox(height: 10),
            ..._spaced([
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
            ]),
          ],
          // Figma's toggle row is 32 tall with 12 around it; ours is 44 for
          // the touch target, so 6 around it keeps the same visible spacing.
          const SizedBox(height: 6),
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
                    size: 18,
                    color: c.ink,
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 6),
          if (accepted)
            AppButton(
              label: l10n.mrCallDriver,
              compact: true,
              onPressed: onCall,
            )
          else
            Row(
              children: [
                Expanded(
                  child: AppButton(
                    label: l10n.mrDecline,
                    variant: AppButtonVariant.secondary,
                    compact: true,
                    onPressed: actionsEnabled ? onDecline : null,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: AppButton(
                    label: l10n.mrAccept,
                    compact: true,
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

/// The detail lines, 6 apart (Figma `197:639`).
List<Widget> _spaced(List<Widget> lines) => [
  for (var i = 0; i < lines.length; i++) ...[
    if (i > 0) const SizedBox(height: 6),
    lines[i],
  ],
];

class _Line extends StatelessWidget {
  const _Line(this.text);

  final String text;

  @override
  Widget build(BuildContext context) =>
      Text(text, style: AppTypography.small(context.colors.ink));
}
