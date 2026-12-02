import 'package:flutter/material.dart';

import '../theme/app_tokens.dart';
import '../theme/app_typography.dart';

/// Checkbox row matching Figma `7:948` (`Checkbox`, node `8:1170`).
class AppCheckbox extends StatelessWidget {
  const AppCheckbox({
    super.key,
    required this.label,
    required this.checked,
    required this.onChanged,
  });

  final String label;
  final bool checked;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return InkWell(
      onTap: () => onChanged(!checked),
      borderRadius: BorderRadius.circular(AppRadii.sm),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 10),
        child: Row(
          children: [
            AnimatedContainer(
              duration: const Duration(milliseconds: 140),
              width: 24,
              height: 24,
              decoration: BoxDecoration(
                color: checked ? c.accent : c.surface,
                borderRadius: BorderRadius.circular(AppRadii.tag),
                border: Border.all(
                  color: checked ? c.accent : c.muted,
                  width: 2,
                ),
              ),
              child: checked
                  ? Icon(Icons.check, size: 16, color: c.onAccent)
                  : null,
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(child: Text(label, style: AppTypography.body(c.ink))),
          ],
        ),
      ),
    );
  }
}
