import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../../../../core/theme/app_tokens.dart';

/// Floating chatbot button with the AutoCare spanner mascot.
///
/// The spanner is a PNG (assets/images/autocare-mascot-body.png, already
/// covered by `assets/images/` in pubspec.yaml). The eyes and eyebrows are
/// painted on top and animated here: the pupils look around, the eyelids
/// blink (sometimes twice), and the brows lift and tilt.
class AutoCareMascotFab extends StatefulWidget {
  const AutoCareMascotFab({
    super.key,
    required this.onPressed,
    this.height = 88,
    this.tooltip = 'Open AutoCare assistant',
  });

  final VoidCallback onPressed;
  final double height;
  final String tooltip;

  /// Off in widget tests (test/flutter_test_config.dart): the face loops
  /// forever, so pumpAndSettle would never settle.
  static bool animate = true;

  @override
  State<AutoCareMascotFab> createState() => _AutoCareMascotFabState();
}

class _AutoCareMascotFabState extends State<AutoCareMascotFab>
    with TickerProviderStateMixin {
  late final AnimationController _face = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 8),
  );
  late final AnimationController _blink = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 5),
  );
  bool _pressed = false;

  // Set when the mascot PNG can't load (not in the repo yet): show a plain
  // round chat button instead of eyes floating over nothing.
  bool _noBody = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final reduceMotion =
        !AutoCareMascotFab.animate ||
        (MediaQuery.maybeDisableAnimationsOf(context) ?? false);
    if (reduceMotion) {
      _face
        ..stop()
        ..value = 0;
      _blink
        ..stop()
        ..value = 0;
    } else if (!_noBody) {
      if (!_face.isAnimating) _face.repeat();
      if (!_blink.isAnimating) _blink.repeat();
    }
  }

  @override
  void dispose() {
    _face.dispose();
    _blink.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final h = widget.height;
    final w = h * _MascotPainter.width / _MascotPainter.height;
    return Semantics(
      button: true,
      label: widget.tooltip,
      child: Tooltip(
        message: widget.tooltip,
        child: GestureDetector(
          // The spanner is narrower than 44 (NFR-04): the tap area is padded
          // to 44 × 44 around it, the picture keeps its own size.
          behavior: HitTestBehavior.opaque,
          onTap: widget.onPressed,
          onTapDown: (_) => setState(() => _pressed = true),
          onTapUp: (_) => setState(() => _pressed = false),
          onTapCancel: () => setState(() => _pressed = false),
          child: SizedBox(
            width: math.max(w, 44),
            height: math.max(h, 44),
            child: Center(
              child: AnimatedScale(
                scale: _pressed ? 0.92 : 1,
                duration: const Duration(milliseconds: 120),
                child: SizedBox(
                  width: w,
                  height: h,
                  child: _noBody
                      ? _fallback(context)
                      : Stack(
                          fit: StackFit.expand,
                          children: [
                            // spanner body sits below the brow area of the canvas
                            Positioned(
                              left: 0,
                              right: 0,
                              top:
                                  h *
                                  _MascotPainter.bodyTop /
                                  _MascotPainter.height,
                              bottom: 0,
                              child: Image.asset(
                                'assets/images/autocare-mascot-body.png',
                                fit: BoxFit.fill,
                                filterQuality: FilterQuality.medium,
                                errorBuilder: (_, _, _) {
                                  WidgetsBinding.instance.addPostFrameCallback((
                                    _,
                                  ) {
                                    if (mounted && !_noBody) {
                                      // Nothing left to animate.
                                      _face.stop();
                                      _blink.stop();
                                      setState(() => _noBody = true);
                                    }
                                  });
                                  return const SizedBox.shrink();
                                },
                              ),
                            ),
                            CustomPaint(
                              painter: _MascotPainter(
                                face: _face,
                                blink: _blink,
                              ),
                            ),
                          ],
                        ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

Widget _fallback(BuildContext context) {
  final c = context.colors;
  return Center(
    child: OverflowBox(
      maxWidth: 56,
      child: Container(
        width: 56,
        height: 56,
        decoration: BoxDecoration(
          color: c.accent,
          shape: BoxShape.circle,
          boxShadow: AppShadows.float,
        ),
        child: Icon(Icons.chat_bubble_outline, color: c.onAccent),
      ),
    ),
  );
}

/// Piecewise keyframes with ease-in-out between stops, like CSS @keyframes.
double _keys(double t, List<List<double>> stops) {
  for (var i = 0; i < stops.length - 1; i++) {
    final a = stops[i], b = stops[i + 1];
    if (t >= a[0] && t <= b[0]) {
      final span = b[0] - a[0];
      final p = span == 0 ? 1.0 : (t - a[0]) / span;
      final e = Curves.easeInOut.transform(p);
      return a[1] + (b[1] - a[1]) * e;
    }
  }
  return stops.last[1];
}

class _Eye {
  const _Eye(
    this.cx,
    this.cy,
    this.rx,
    this.ry,
    this.px,
    this.py,
    this.prx,
    this.pry,
  );
  final double cx, cy, rx, ry, px, py, prx, pry;
}

class _MascotPainter extends CustomPainter {
  _MascotPainter({required this.face, required this.blink})
    : super(repaint: Listenable.merge([face, blink]));

  final Animation<double> face;
  final Animation<double> blink;

  // Artwork coordinate space (matches autocare-mascot.svg's viewBox).
  static const width = 690.0;
  static const height = 1670.0;
  static const bodyTop = 155.0;

  static const _left = _Eye(217, 304, 77, 102, 240, 322, 30, 38);
  static const _right = _Eye(489, 301, 90, 122, 454, 293, 34, 44);

  static const _ink = Color(0xFF0B0B0B);
  static const _lidColor = Color(0xFFC3C7CA);
  static const _shade = Color(0xFFDFE4E7);

  static final Path _browL = _poly(_browLeft);
  static final Path _browR = _poly(_browRight);

  static Path _poly(List<double> p) {
    final path = Path()..moveTo(p[0], p[1]);
    for (var i = 2; i < p.length; i += 2) {
      path.lineTo(p[i], p[i + 1]);
    }
    return path..close();
  }

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / width, size.height / height);

    final t = face.value; // 0..1 over 8 s
    final b = blink.value; // 0..1 over 5 s

    // where the pupils glance (in artwork units)
    final lookX = _keys(t, [
      [0, 0],
      [.14, 0],
      [.20, 24],
      [.32, 24],
      [.38, 8],
      [.48, 8],
      [.54, -14],
      [.66, -14],
      [.72, 14],
      [.84, 14],
      [.92, 0],
      [1, 0],
    ]);
    final lookY = _keys(t, [
      [0, 0],
      [.14, 0],
      [.20, -4],
      [.32, -4],
      [.38, -26],
      [.48, -26],
      [.54, 8],
      [.66, 8],
      [.72, 14],
      [.84, 14],
      [.92, 0],
      [1, 0],
    ]);

    // eyelid closed amount 0..1: one blink, then a quick double blink
    final lid = _keys(b, [
      [0, 0],
      [.40, 0],
      [.43, 1],
      [.46, 0],
      [.84, 0],
      [.855, 1],
      [.87, 0],
      [.885, 1],
      [.90, 0],
      [1, 0],
    ]);

    _paintEye(canvas, _left, lookX, lookY, lid);
    _paintEye(canvas, _right, lookX, lookY, lid);

    // brows: both lift in surprise, then the right one goes up alone
    final liftBoth = _keys(t, [
      [0, 0],
      [.34, 0],
      [.38, 1],
      [.43, 1],
      [.46, 0],
      [1, 0],
    ]);
    final curious = _keys(t, [
      [0, 0],
      [.60, 0],
      [.64, 1],
      [.80, 1],
      [.86, 0],
      [1, 0],
    ]);
    _paintBrow(
      canvas,
      _browL,
      const Alignment(.4, .2),
      dy: -26 * liftBoth + 6 * curious,
      deg: 4 * liftBoth - 3 * curious,
    );
    _paintBrow(
      canvas,
      _browR,
      const Alignment(-.4, .2),
      dy: -26 * liftBoth - 30 * curious,
      deg: -4 * liftBoth - 8 * curious,
    );

    canvas.restore();
  }

  void _paintEye(
    Canvas canvas,
    _Eye e,
    double lookX,
    double lookY,
    double lid,
  ) {
    final oval = Rect.fromCenter(
      center: Offset(e.cx, e.cy),
      width: e.rx * 2,
      height: e.ry * 2,
    );
    canvas.save();
    canvas.clipPath(Path()..addOval(oval));
    canvas.drawOval(oval, Paint()..color = _shade);
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(e.cx + e.rx * .12, e.cy - e.ry * .08),
        width: e.rx * 1.92,
        height: e.ry * 1.94,
      ),
      Paint()..color = Colors.white,
    );
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(e.px + lookX, e.py + lookY),
        width: e.prx * 2,
        height: e.pry * 2,
      ),
      Paint()..color = _ink,
    );
    if (lid > 0) {
      // lid edge travels from above the eye to below it
      final edgeY = ui.lerpDouble(e.cy - e.ry - 10, e.cy + e.ry + 20, lid)!;
      final lidPath = Path()
        ..moveTo(e.cx - e.rx - 10, e.cy - e.ry - 20)
        ..lineTo(e.cx + e.rx + 10, e.cy - e.ry - 20)
        ..lineTo(e.cx + e.rx + 10, edgeY)
        ..quadraticBezierTo(e.cx, edgeY + e.ry * .35, e.cx - e.rx - 10, edgeY)
        ..close();
      canvas.drawPath(lidPath, Paint()..color = _lidColor);
      canvas.drawPath(
        Path()
          ..moveTo(e.cx + e.rx + 10, edgeY)
          ..quadraticBezierTo(
            e.cx,
            edgeY + e.ry * .35,
            e.cx - e.rx - 10,
            edgeY,
          ),
        Paint()
          ..color = _ink
          ..style = PaintingStyle.stroke
          ..strokeWidth = 9
          ..strokeCap = StrokeCap.round,
      );
    }
    canvas.restore();
    canvas.drawOval(
      oval,
      Paint()
        ..color = _ink
        ..style = PaintingStyle.stroke
        ..strokeWidth = 14,
    );
  }

  void _paintBrow(
    Canvas canvas,
    Path brow,
    Alignment pivot, {
    required double dy,
    required double deg,
  }) {
    final bounds = brow.getBounds();
    final origin = pivot.withinRect(bounds);
    canvas.save();
    canvas.translate(origin.dx, origin.dy + dy);
    canvas.rotate(deg * math.pi / 180);
    canvas.translate(-origin.dx, -origin.dy);
    canvas.drawPath(brow, Paint()..color = _ink);
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _MascotPainter old) => false;
}

// Eyebrow outlines traced from the artwork (x, y pairs).
const _browLeft = <double>[
  280,
  75,
  275,
  71,
  270,
  72,
  263,
  84,
  253,
  94,
  241,
  101,
  228,
  106,
  189,
  116,
  170,
  126,
  154,
  141,
  144,
  155,
  135,
  174,
  134,
  179,
  135,
  183,
  139,
  186,
  144,
  185,
  168,
  164,
  186,
  154,
  202,
  149,
  234,
  145,
  257,
  140,
  268,
  136,
  276,
  131,
  283,
  122,
  286,
  110,
  285,
  89,
];
const _browRight = <double>[
  444,
  26,
  439,
  36,
  437,
  43,
  436,
  66,
  441,
  79,
  447,
  86,
  453,
  90,
  467,
  95,
  511,
  102,
  531,
  108,
  543,
  114,
  559,
  126,
  573,
  140,
  589,
  160,
  591,
  161,
  596,
  160,
  598,
  155,
  598,
  151,
  595,
  138,
  588,
  120,
  577,
  101,
  571,
  93,
  559,
  81,
  548,
  73,
  532,
  65,
  520,
  61,
  495,
  56,
  482,
  52,
  469,
  45,
  462,
  38,
  453,
  23,
  448,
  23,
];
