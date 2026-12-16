import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../theme/app_tokens.dart';
import '../theme/app_typography.dart';
import 'app_haptics.dart';

/// Button variants from Figma `7:948` (`Button`, node `8:1019`).
///
/// - [primary]: one per screen, accent fill with warm button shadow.
/// - [secondary]: outline button (`1.5px` accent border on surface).
/// - [ghost]: quiet action on surface with subtle card shadow.
enum AppButtonVariant { primary, secondary, ghost }

class AppButton extends StatefulWidget {
  const AppButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.variant = AppButtonVariant.primary,
    this.isLoading = false,
    this.icon,
    this.enableHaptics = true,
    this.shakeTrigger = 0,
    this.compact = false,
  });

  final String label;
  final VoidCallback? onPressed;
  final AppButtonVariant variant;
  final bool isLoading;
  final IconData? icon;
  final bool enableHaptics;

  /// Increment this counter whenever a submission or validation error occurs to
  /// trigger error haptics and a damped horizontal shake animation (honors
  /// `Reduce motion` by keeping haptics while skipping motion).
  final int shakeTrigger;

  /// 44 dp tall instead of 52, for buttons inside a card or sheet (Figma
  /// sheet M: request cards, M6, M7). Still a 44 dp touch target (NFR-04).
  final bool compact;

  @override
  State<AppButton> createState() => _AppButtonState();
}

class _AppButtonState extends State<AppButton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _shakeController;
  bool _secondPulseSent = false;

  @override
  void initState() {
    super.initState();
    _shakeController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 380),
    )..addListener(_onShakeTick);
  }

  @override
  void didUpdateWidget(covariant AppButton oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.shakeTrigger != oldWidget.shakeTrigger &&
        widget.shakeTrigger > 0) {
      _triggerErrorFeedback();
    }
  }

  void _onShakeTick() {
    if (widget.enableHaptics &&
        !_secondPulseSent &&
        _shakeController.value >= 0.35) {
      _secondPulseSent = true;
      HapticFeedback.heavyImpact();
    }
  }

  void _triggerErrorFeedback() {
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    if (reduceMotion) {
      if (widget.enableHaptics) {
        AppHaptics.error();
      }
      return;
    }

    _secondPulseSent = false;
    if (widget.enableHaptics) {
      HapticFeedback.heavyImpact();
    }
    _shakeController.forward(from: 0);
  }

  @override
  void dispose() {
    _shakeController
      ..removeListener(_onShakeTick)
      ..dispose();
    super.dispose();
  }

  void _handleTap() {
    if (widget.enableHaptics) {
      if (widget.variant == AppButtonVariant.primary) {
        AppHaptics.primaryTap();
      } else {
        AppHaptics.tap();
      }
    }
    widget.onPressed?.call();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final enabled = !widget.isLoading && widget.onPressed != null;

    final Color bg;
    final Color fg;
    final Border? border;
    final List<BoxShadow> shadow;

    switch (widget.variant) {
      case AppButtonVariant.primary:
        bg = enabled ? c.accent : c.accent.withValues(alpha: 0.45);
        fg = c.onAccent;
        border = null;
        shadow = enabled ? AppShadows.button : const [];
      case AppButtonVariant.secondary:
        bg = c.surface;
        fg = enabled ? c.accent : c.muted;
        border = Border.all(color: enabled ? c.accent : c.line, width: 1.5);
        shadow = const [];
      case AppButtonVariant.ghost:
        bg = c.surface;
        fg = enabled ? c.ink : c.muted;
        border = null;
        shadow = enabled ? AppShadows.card : const [];
    }

    // A disabled InkWell drops its button semantics, so a screen reader would
    // read the label as plain text. Say it's a button, and whether it's on
    // (NFR-04, #167).
    final button = Semantics(
      button: true,
      enabled: enabled,
      child: _decorated(c, bg, fg, border, shadow, enabled),
    );

    return AnimatedBuilder(
      animation: _shakeController,
      child: button,
      builder: (context, child) {
        final t = _shakeController.value;
        if (t == 0 || t == 1) return child!;
        // Damped 3-cycle horizontal shake: peak ±10px decaying smoothly to 0.
        final dx = math.sin(t * math.pi * 6) * 10 * (1 - t);
        return Transform.translate(offset: Offset(dx, 0), child: child);
      },
    );
  }

  Widget _decorated(
    AutoCareColors c,
    Color bg,
    Color fg,
    Border? border,
    List<BoxShadow> shadow,
    bool enabled,
  ) {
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
            constraints: BoxConstraints(
              minHeight: widget.compact ? 44 : 52,
              minWidth: double.infinity,
            ),
            child: Padding(
              padding: EdgeInsets.symmetric(
                horizontal: AppSpacing.lg,
                vertical: widget.compact ? 12 : 14,
              ),
              child: Center(
                child: widget.isLoading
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
                          if (widget.icon != null) ...[
                            Icon(widget.icon, size: 20, color: fg),
                            const SizedBox(width: AppSpacing.sm),
                          ],
                          Flexible(
                            child: Text(
                              widget.label,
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
