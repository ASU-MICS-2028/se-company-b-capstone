import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../core/widgets/design_system.dart';

/// A0 · "Get started" pill. Slide the car to start, or just tap it.
///
/// Sliding is never the only way in. A tap, a screen reader's activate
/// gesture, a switch or a keyboard's Enter all start straight away, so the
/// pill works for people with tremors and for TalkBack users (NFR-11). With
/// Reduce motion on, the car jumps instead of gliding.
class SlideToStart extends StatefulWidget {
  const SlideToStart({
    super.key,
    required this.label,
    required this.onCompleted,
  });

  final String label;
  final VoidCallback onCompleted;

  @override
  State<SlideToStart> createState() => _SlideToStartState();
}

class _SlideToStartState extends State<SlideToStart>
    with SingleTickerProviderStateMixin {
  static const double _height = 56;
  static const double _inset = 8;
  static const double _knob = 40;

  /// Let go past this share of the track and the slide finishes by itself.
  static const double _completeAt = 0.7;

  late final AnimationController _progress = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 180),
  );
  bool _completing = false;

  @override
  void dispose() {
    _progress.dispose();
    super.dispose();
  }

  bool get _reduceMotion =>
      MediaQuery.maybeDisableAnimationsOf(context) ?? false;

  Future<void> _moveTo(double target) async {
    if (_reduceMotion) {
      _progress.value = target;
    } else {
      await _progress.animateTo(target, curve: Curves.easeOut);
    }
  }

  Future<void> _complete() async {
    if (_completing) return;
    _completing = true;
    HapticFeedback.mediumImpact();
    await _moveTo(1);
    if (!mounted) return;
    widget.onCompleted();
    // Back on this screen later, the car is home again.
    _progress.value = 0;
    _completing = false;
  }

  void _onDragUpdate(DragUpdateDetails d, double track) {
    if (_completing || track <= 0) return;
    final rtl = Directionality.of(context) == TextDirection.rtl;
    final dx = rtl ? -d.primaryDelta! : d.primaryDelta!;
    _progress.value = (_progress.value + dx / track).clamp(0.0, 1.0);
  }

  void _onDragEnd(DragEndDetails d) {
    if (_completing) return;
    final rtl = Directionality.of(context) == TextDirection.rtl;
    final v = (rtl ? -1 : 1) * d.primaryVelocity!;
    if (_progress.value >= _completeAt || v > 900) {
      _complete();
    } else {
      _moveTo(0);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: widget.label,
      hint: 'Slide or tap to start',
      onTap: _complete,
      excludeSemantics: true,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(AppRadii.pill),
          boxShadow: AppShadows.float,
        ),
        child: Material(
          color: Colors.transparent,
          borderRadius: BorderRadius.circular(AppRadii.pill),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            key: const Key('slide_to_start'),
            onTap: _complete,
            child: SizedBox(
              height: _height,
              width: double.infinity,
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final track = constraints.maxWidth - 2 * _inset - _knob;
                  return GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onHorizontalDragUpdate: (d) => _onDragUpdate(d, track),
                    onHorizontalDragEnd: _onDragEnd,
                    child: AnimatedBuilder(
                      animation: _progress,
                      builder: (context, _) {
                        final p = _progress.value;
                        final offset = p * track;
                        return Stack(
                          children: [
                            // The trail the car leaves behind.
                            PositionedDirectional(
                              start: _inset,
                              top: _inset,
                              bottom: _inset,
                              width: _knob + offset,
                              child: DecoratedBox(
                                decoration: BoxDecoration(
                                  color: AppColors.accent.withValues(
                                    alpha: 0.12,
                                  ),
                                  borderRadius: BorderRadius.circular(
                                    AppRadii.pill,
                                  ),
                                ),
                              ),
                            ),
                            Positioned.fill(
                              child: Opacity(
                                opacity: (1 - p * 1.6).clamp(0.0, 1.0),
                                child: Padding(
                                  padding: const EdgeInsetsDirectional.only(
                                    start: _inset + _knob,
                                    end: 20,
                                  ),
                                  child: Row(
                                    children: [
                                      Expanded(
                                        child: Center(
                                          child: Text(
                                            widget.label,
                                            style: const TextStyle(
                                              fontFamily:
                                                  AppTypography.bodyFont,
                                              fontSize: 16,
                                              fontWeight: FontWeight.w600,
                                              color: AppColors.ink,
                                            ),
                                          ),
                                        ),
                                      ),
                                      const Text(
                                        '›››',
                                        style: TextStyle(
                                          fontFamily: AppTypography.bodyFont,
                                          fontSize: 18,
                                          fontWeight: FontWeight.w700,
                                          letterSpacing: 2,
                                          color: AppColors.accent,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                            PositionedDirectional(
                              start: _inset + offset,
                              top: _inset,
                              child: Container(
                                key: const Key('slide_to_start_knob'),
                                width: _knob,
                                height: _knob,
                                decoration: const BoxDecoration(
                                  color: AppColors.accent,
                                  shape: BoxShape.circle,
                                ),
                                child: const Icon(
                                  Icons.directions_car_filled_rounded,
                                  color: Colors.white,
                                  size: 20,
                                ),
                              ),
                            ),
                          ],
                        );
                      },
                    ),
                  );
                },
              ),
            ),
          ),
        ),
      ),
    );
  }
}
