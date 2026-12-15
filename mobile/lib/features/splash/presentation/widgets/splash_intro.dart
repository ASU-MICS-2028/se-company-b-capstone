import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'kente_wheel.dart';

/// Animated launch intro (#130).
///
/// The Kente Wheel rolls in, settles upright, then the view zooms through its
/// hub and the first app screen ([child]) opens out of the middle. The whole
/// thing takes 1.35 s and runs on top of [child], which is built and laid out
/// underneath from the first frame, so the intro never delays the app.
///
/// - The zoom waits until [isReady] returns true (for example, once the
///   session check has finished). Until then the wheel idles with a gentle
///   spin. [readyChanges] should emit whenever readiness may have changed.
/// - A tap skips straight to the zoom.
/// - With the system reduce-motion setting on, it becomes a short fade.
///
/// The native launch screen is a plain background in the same colour
/// ([KenteColors.cream] / [KenteColors.ink]), so the hand-off is invisible.
class SplashIntro extends StatefulWidget {
  const SplashIntro({
    super.key,
    required this.child,
    this.isReady,
    this.readyChanges,
    this.onFinished,
  });

  final Widget child;
  final bool Function()? isReady;
  final Stream<Object?>? readyChanges;
  final VoidCallback? onFinished;

  /// Key of the overlay while the intro is showing (used in tests).
  static const Key overlayKey = Key('splash-intro-overlay');

  @override
  State<SplashIntro> createState() => _SplashIntroState();
}

/// Timeline of the full intro, in seconds.
class _Timeline {
  const _Timeline._();

  static const double rollEnd = 0.55;
  static const double settleEnd = 0.72;
  static const double zoomStart = 0.80;
  static const double zoomEnd = 1.35;
  static const double total = 1.35;
}

class _SplashIntroState extends State<SplashIntro>
    with TickerProviderStateMixin {
  late final AnimationController _main;
  late final AnimationController _idle;
  StreamSubscription<Object?>? _readySub;

  bool _started = false;
  bool _reduceMotion = false;
  bool _holding = false;
  bool _done = false;

  bool get _ready => widget.isReady?.call() ?? true;

  double get _t => _main.value * _Timeline.total;

  @override
  void initState() {
    super.initState();
    _main =
        AnimationController(
            vsync: this,
            duration: Duration(milliseconds: (_Timeline.total * 1000).round()),
          )
          ..addListener(_onTick)
          ..addStatusListener(_onStatus);
    _idle = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    );
    _readySub = widget.readyChanges?.listen((_) => _onReadyChanged());
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    _reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    if (_reduceMotion) {
      _main.duration = const Duration(milliseconds: 250);
      if (_ready) _main.forward();
    } else {
      _main.forward();
    }
  }

  void _onTick() {
    if (_reduceMotion || _holding || _main.isCompleted) return;
    if (_t >= _Timeline.zoomStart && _t < _Timeline.zoomEnd && !_ready) {
      _hold();
    }
  }

  void _hold() {
    _holding = true;
    _main.stop();
    _main.value = _Timeline.zoomStart / _Timeline.total;
    _idle.repeat();
  }

  void _onReadyChanged() {
    if (!mounted || _done || !_ready) return;
    if (_reduceMotion) {
      if (!_main.isAnimating) _main.forward();
      return;
    }
    if (_holding) {
      _holding = false;
      _idle.stop();
      _main.forward();
    }
  }

  void _onStatus(AnimationStatus status) {
    if (status == AnimationStatus.completed && !_done) {
      setState(() => _done = true);
      widget.onFinished?.call();
    }
  }

  void _skip() {
    if (_done || _reduceMotion) return;
    if (_t < _Timeline.zoomStart) {
      _main.value = _Timeline.zoomStart / _Timeline.total;
    }
    if (!_ready) {
      if (!_holding) _hold();
      return;
    }
    _main.forward();
  }

  @override
  void dispose() {
    _readySub?.cancel();
    _main.dispose();
    _idle.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_done) return widget.child;

    final dark = Theme.of(context).brightness == Brightness.dark;
    return AnimatedBuilder(
      animation: Listenable.merge([_main, _idle]),
      child: widget.child,
      builder: (context, child) {
        final t = _reduceMotion ? 0.0 : _t;
        final zoom = _seg(t, _Timeline.zoomStart, _Timeline.zoomEnd);
        final screenScale = _reduceMotion
            ? 1.0
            : 1.08 - 0.08 * _easeOutCubic(zoom);
        return Stack(
          fit: StackFit.expand,
          children: [
            Transform.scale(scale: screenScale, child: child),
            GestureDetector(
              key: SplashIntro.overlayKey,
              behavior: HitTestBehavior.opaque,
              onTap: _skip,
              child: Semantics(
                label: 'Nkenten AutoCare', // l10n-ignore: brand name
                child: CustomPaint(
                  size: Size.infinite,
                  painter: _IntroPainter(
                    t: t,
                    idleAngle: _idle.value * 2 * math.pi,
                    fade: _reduceMotion ? _main.value : 0,
                    reduceMotion: _reduceMotion,
                    dark: dark,
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}

class _IntroPainter extends CustomPainter {
  _IntroPainter({
    required this.t,
    required this.idleAngle,
    required this.fade,
    required this.reduceMotion,
    required this.dark,
  });

  final double t;
  final double idleAngle;
  final double fade;
  final bool reduceMotion;
  final bool dark;

  Color get _bg => dark ? KenteColors.ink : KenteColors.cream;
  Color get _line => dark ? KenteColors.cream : KenteColors.ink;

  @override
  void paint(Canvas canvas, Size size) {
    final r = math.min(size.width, size.height * 0.55) * 0.2;
    final center = Offset(size.width / 2, size.height * 0.47);

    if (reduceMotion) {
      final opacity = 1 - fade;
      canvas.saveLayer(
        Offset.zero & size,
        Paint()..color = Color.fromRGBO(0, 0, 0, opacity),
      );
      canvas.drawRect(Offset.zero & size, Paint()..color = _bg);
      canvas
        ..save()
        ..translate(center.dx, center.dy);
      KenteWheel.paint(canvas, radius: r, tyreColor: _line, grooveColor: _bg);
      canvas
        ..restore()
        ..restore();
      return;
    }

    final ground = center.dy + r;

    // Roll in. Start far enough left that the roll ends on a whole half-turn,
    // so the logo always lands upright (the mark has 180° symmetry).
    final turns = ((center.dx + r + 20) / (math.pi * r)).ceil();
    final x0 = center.dx - turns * math.pi * r;
    final roll = _seg(t, 0, _Timeline.rollEnd);
    final p = roll < 1 ? _easeOutBack(roll) : 1.0;
    final cx = x0 + (center.dx - x0) * p;
    var rotation = (cx - x0) / r + idleAngle; // rolling without slipping

    final speed = roll < 1
        ? (_easeOutBackSlope(roll) * (center.dx - x0) / (2.6 * size.width))
              .clamp(0.0, 1.0)
        : 0.0;

    // Settle: a small squash anchored at the ground.
    var sx = 1.0, sy = 1.0;
    final settle = _seg(t, _Timeline.rollEnd, _Timeline.settleEnd);
    if (settle > 0 && settle < 1) {
      final k = math.sin(math.pi * settle) * 0.045;
      sx = 1 + k;
      sy = 1 - k;
    }

    // Zoom through the hub.
    final zoom = _seg(t, _Timeline.zoomStart, _Timeline.zoomEnd);
    final z = zoom * zoom * zoom;
    final scale = 1 + 15 * z;
    rotation += 0.7 * z;
    final hubOpacity = 1 - _easeOutCubic(_seg(zoom, 0, 0.45));
    final hubScale = 1 + 0.6 * zoom;
    final iris = _easeOutCubic(_seg(zoom, 0, 0.5));
    final holeRadius =
        KenteWheel.innerRadius * (r / KenteWheel.outerRadius) * scale * iris;

    // Background with the opening hole the next screen shows through.
    final bg = Path()
      ..fillType = PathFillType.evenOdd
      ..addRect(Offset.zero & size);
    if (holeRadius > 0.5) {
      bg.addOval(
        Rect.fromCircle(center: Offset(cx, center.dy), radius: holeRadius),
      );
    }
    canvas.drawPath(bg, Paint()..color = _bg);

    if (zoom == 0) {
      // Ground shadow.
      canvas.drawOval(
        Rect.fromCenter(
          center: Offset(cx, ground + 4),
          width: r * 1.7,
          height: r * 0.14,
        ),
        Paint()..color = Color.fromRGBO(0, 0, 0, dark ? 0.26 : 0.12),
      );
      // Speed lines trailing the wheel.
      if (speed > 0.05) {
        final linePaint = Paint()
          ..color = _line.withValues(alpha: 0.55 * speed)
          ..strokeWidth = math.max(2.5, r * 0.07)
          ..strokeCap = StrokeCap.round;
        final x2 = cx - r * 1.05;
        const lines = [(-0.45, 0.8), (0.0, 1.0), (0.45, 0.65)];
        for (final (dy, length) in lines) {
          final y = center.dy + dy * r;
          canvas.drawLine(
            Offset(x2 - r * 1.6 * speed * length, y),
            Offset(x2, y),
            linePaint,
          );
        }
      }
    }

    canvas
      ..save()
      ..translate(cx, ground)
      ..scale(sx, sy)
      ..translate(-cx, -ground)
      ..translate(cx, center.dy);
    KenteWheel.paint(
      canvas,
      radius: r * scale,
      tyreColor: _line,
      grooveColor: _bg,
      rotation: rotation,
      hubOpacity: hubOpacity,
      hubScale: hubScale,
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(_IntroPainter old) =>
      old.t != t ||
      old.idleAngle != idleAngle ||
      old.fade != fade ||
      old.reduceMotion != reduceMotion ||
      old.dark != dark;
}

double _seg(double t, double a, double b) =>
    ((t - a) / (b - a)).clamp(0.0, 1.0);

double _easeOutCubic(double u) => 1 - math.pow(1 - u, 3).toDouble();

const double _back = 0.9;

double _easeOutBack(double u) {
  final v = u - 1;
  return 1 + (_back + 1) * v * v * v + _back * v * v;
}

double _easeOutBackSlope(double u) {
  final v = u - 1;
  return 3 * (_back + 1) * v * v + 2 * _back * v;
}
