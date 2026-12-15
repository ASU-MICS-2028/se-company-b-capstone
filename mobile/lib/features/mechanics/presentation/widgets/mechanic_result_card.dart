import 'package:flutter/material.dart';

import '../../../../core/widgets/design_system.dart';
import '../../domain/entities/availability.dart';
import '../../domain/entities/search_results.dart';
import '../../domain/mechanic_display.dart';
import '../utils/mechanic_text.dart';
import '../../../../l10n/l10n.dart';

/// A result card from F3: initials, name, DEMO tag, distance, availability.
class MechanicResultCard extends StatelessWidget {
  const MechanicResultCard({
    super.key,
    required this.match,
    this.onTap,
    this.onContact,
    this.now,
  });

  final MechanicMatch match;

  /// Opens the profile (F7).
  final VoidCallback? onTap;

  /// Shows context.l10n.mechContactGarage on the best match (F8).
  final VoidCallback? onContact;

  /// For tests; defaults to the current time.
  final DateTime? now;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final dotColour = switch (match.availability.status) {
      AvailabilityStatus.available => c.ok,
      AvailabilityStatus.busy => c.warn,
      AvailabilityStatus.unavailable => c.overdue,
      AvailabilityStatus.unknown => c.unknown,
    };

    return Material(
      color: c.surface,
      borderRadius: BorderRadius.circular(20),
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            boxShadow: AppShadows.card,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: c.stage,
                      borderRadius: BorderRadius.circular(AppRadii.field),
                      border: Border.all(color: c.line),
                    ),
                    child: ExcludeSemantics(
                      child: Text(
                        initials(match.name),
                        style: AppTypography.label(c.ink),
                      ),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Wrap(
                          spacing: 6,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            Text(
                              displayName(match.name),
                              style: AppTypography.label(c.ink),
                            ),
                            if (match.isDemo)
                              const AppTag(kind: AppTagKind.demo),
                          ],
                        ),
                        const SizedBox(height: 2),
                        Text(
                          distanceLine(
                            context.l10n,
                            match.neighbourhood,
                            match.distanceKm,
                          ),
                          style: AppTypography.caption(c.muted),
                        ),
                      ],
                    ),
                  ),
                  if (onTap != null)
                    Icon(Icons.chevron_right, size: 20, color: c.ink),
                ],
              ),
              const SizedBox(height: AppSpacing.sm),
              Row(
                children: [
                  ExcludeSemantics(
                    child: Container(
                      width: 8,
                      height: 8,
                      decoration: BoxDecoration(
                        color: dotColour,
                        shape: BoxShape.circle,
                      ),
                    ),
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      availabilityLine(
                        context.l10n,
                        match.availability,
                        now ?? DateTime.now(),
                      ),
                      style: AppTypography.small(c.muted),
                    ),
                  ),
                ],
              ),
              if (onContact != null) ...[
                const SizedBox(height: AppSpacing.sm),
                AppButton(
                  label: context.l10n.mechContactGarage,
                  onPressed: onContact,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
