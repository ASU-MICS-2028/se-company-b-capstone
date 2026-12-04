import 'package:flutter/material.dart';

import '../../../../core/widgets/design_system.dart';
import '../../domain/entities/search_query.dart';

/// "Search within" pill control from F1: 10 / 20 / 40 km.
class RadiusSelector extends StatelessWidget {
  const RadiusSelector({
    super.key,
    required this.selectedKm,
    required this.onChanged,
  });

  final int selectedKm;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Container(
      padding: const EdgeInsets.all(AppSpacing.xs),
      decoration: BoxDecoration(
        color: c.surface,
        borderRadius: BorderRadius.circular(AppRadii.pill),
        boxShadow: AppShadows.card,
      ),
      child: Row(
        children: [
          for (final km in searchRadiiKm)
            Expanded(
              child: Semantics(
                button: true,
                selected: km == selectedKm,
                child: InkWell(
                  borderRadius: BorderRadius.circular(AppRadii.pill),
                  onTap: () => onChanged(km),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 150),
                    padding: const EdgeInsets.symmetric(vertical: 11),
                    decoration: BoxDecoration(
                      color: km == selectedKm ? c.accent : Colors.transparent,
                      borderRadius: BorderRadius.circular(AppRadii.pill),
                    ),
                    alignment: Alignment.center,
                    child: Text(
                      '$km km',
                      style: AppTypography.label(
                        km == selectedKm ? c.onAccent : c.ink,
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
