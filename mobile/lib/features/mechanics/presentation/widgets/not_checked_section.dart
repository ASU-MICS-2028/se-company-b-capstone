import 'package:flutter/material.dart';

import '../../../../core/widgets/design_system.dart';
import '../../domain/entities/search_results.dart';
import '../utils/mechanic_text.dart';
import 'mechanic_result_card.dart';
import '../../../../l10n/l10n.dart';

/// Collapsed list of mechanics not checked for this service (matching spec rule 4).
/// Kept apart from assessed results so the two never look alike.
/// Each card is tagged self-reported or pending, never assessed.
AppTagKind verificationTag(ServiceVerification v) => switch (v) {
  ServiceVerification.assessed => AppTagKind.assessed,
  ServiceVerification.pending => AppTagKind.pending,
  ServiceVerification.selfReported => AppTagKind.selfReported,
};

class NotCheckedSection extends StatefulWidget {
  const NotCheckedSection({
    super.key,
    required this.matches,
    required this.serviceLabel,
    this.onOpenMechanic,
  });

  final List<MechanicMatch> matches;
  final String serviceLabel;

  /// Opens a mechanic's profile (F7) by id.
  final ValueChanged<String>? onOpenMechanic;

  @override
  State<NotCheckedSection> createState() => _NotCheckedSectionState();
}

class _NotCheckedSectionState extends State<NotCheckedSection> {
  bool _expanded = false;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Material(
          color: c.surface,
          borderRadius: BorderRadius.circular(AppRadii.banner),
          child: InkWell(
            borderRadius: BorderRadius.circular(AppRadii.banner),
            onTap: () => setState(() => _expanded = !_expanded),
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.base,
                vertical: 14,
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          notCheckedLabel(
                            context.l10n,
                            widget.matches.length,
                            widget.serviceLabel,
                          ),
                          style: AppTypography.label(c.ink),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          context.l10n.mechNotCheckedByNkenten,
                          style: AppTypography.caption(c.muted),
                        ),
                      ],
                    ),
                  ),
                  Icon(
                    _expanded ? Icons.expand_less : Icons.expand_more,
                    color: c.ink,
                    semanticLabel: _expanded
                        ? context.l10n.commonHide
                        : context.l10n.commonShow,
                  ),
                ],
              ),
            ),
          ),
        ),
        if (_expanded)
          for (final m in widget.matches) ...[
            const SizedBox(height: AppSpacing.md),
            Align(
              alignment: Alignment.centerLeft,
              child: AppTag(kind: verificationTag(m.verification)),
            ),
            const SizedBox(height: AppSpacing.xs),
            MechanicResultCard(
              match: m,
              onTap: widget.onOpenMechanic == null
                  ? null
                  : () => widget.onOpenMechanic!(m.id),
            ),
          ],
      ],
    );
  }
}
