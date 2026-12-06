import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../theme/app_tokens.dart';
import '../theme/app_typography.dart';

/// Button variants from Figma `7:948` (`Button`, node `8:1019`).
///
/// - [primary]: one per screen, accent fill with warm button shadow.
/// - [secondary]: outline button (`1.5px` accent border on surface).
/// - [ghost]: quiet action on surface with subtle card shadow.
enum AppButtonVariant { primary, secondary, ghost }

class AppButton extends StatelessWidget {
  const AppButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.variant = AppButtonVariant.primary,
    this.isLoading = false,
    this.icon,
    this.enableHaptics = true,
  });

  final String label;
  final VoidCallback? onPressed;
  final AppButtonVariant variant;
  final bool isLoading;
  final IconData? icon;
  final bool enableHaptics;

  void _handleTap() {
    if (enableHaptics) {
      if (variant == AppButtonVariant.primary) {
        HapticFeedback.mediumImpact();
      } else {
        HapticFeedback.lightImpact();
      }
    }
    onPressed?.call();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final enabled = !isLoading && onPressed != null;

    final Color bg;
    final Color fg;
    final Border? border;
    final List<BoxShadow> shadow;

    switch (variant) {
      case AppButtonVariant.primary:
        bg = enabled ? c.accent : c.accent.withValues(alpha: 0.45);
        fg = c.onAccent;
        border = null;
        shadow = enabled ? AppShadows.button : const [];
      case AppButtonVariant.secondary:
        bg = c.surface;
        fg = enabled ? c.accent : c.muted;
        border = Border.all(
          color: enabled ? c.accent : c.line,
          width: 1.5,
        );
        shadow = const [];
      case AppButtonVariant.ghost:
        bg = c.surface;
        fg = enabled ? c.ink : c.muted;
        border = null;
        shadow = enabled ? AppShadows.card : const [];
    }

    return DecoratedBox(
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(AppRadii.lg),
        border: border,
        boxShadow: shadow,
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(AppRadii.lg),
        child: InkWell(
          onTap: enabled ? _handleTap : null,
          borderRadius: BorderRadius.circular(AppRadii.lg),
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              minHeight: 52,
              minWidth: double.infinity,
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.lg,
                vertical: 14,
              ),
              child: Center(
                child: isLoading
                    ? SizedBox(
                        height: 20,
                        width: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: fg,
                        ),
                      )
                    : Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if (icon != null) ...[
                            Icon(icon, size: 20, color: fg),
                            const SizedBox(width: AppSpacing.sm),
                          ],
                          Flexible(
                            child: Text(
                              label,
                              textAlign: TextAlign.center,
                              style: AppTypography.label(fg),
                            ),
                          ),
                        ],
                      ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
