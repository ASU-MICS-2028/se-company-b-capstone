import 'package:flutter/material.dart';

import '../theme/app_tokens.dart';
import '../theme/app_typography.dart';

/// Single-choice card matching Figma `7:948` (`Option`, node `8:1160`).
/// Rule-input questions always include an "I don't know" option.
class AppOptionTile extends StatelessWidget {
  const AppOptionTile({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
    this.hint,
  });

  final String label;
  final String? hint;
  final bool selected;

  /// Null disables the tile.
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Semantics(
      enabled: onTap != null,
      selected: selected,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: c.surface,
          borderRadius: BorderRadius.circular(AppRadii.field),
          border: selected ? Border.all(color: c.accent, width: 2) : null,
          boxShadow: AppShadows.card,
        ),
        child: Material(
          color: Colors.transparent,
          borderRadius: BorderRadius.circular(AppRadii.field),
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(AppRadii.field),
            child: Padding(
              // 12 + 20 + 12 = a 44 dp tap target (NFR-04).
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              child: Row(
                children: [
                  _RadioRing(selected: selected),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(label, style: AppTypography.label(c.ink)),
                        if (hint != null) ...[
                          const SizedBox(height: AppSpacing.xxs),
                          Text(hint!, style: AppTypography.small(c.muted)),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _RadioRing extends StatelessWidget {
  const _RadioRing({required this.selected});

  final bool selected;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return AnimatedContainer(
      duration: const Duration(milliseconds: 140),
      width: 20,
      height: 20,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: selected ? c.surface : Colors.transparent,
        border: Border.all(
          color: selected ? c.accent : c.muted,
          width: selected ? 6 : 1.75,
        ),
      ),
    );
  }
}
