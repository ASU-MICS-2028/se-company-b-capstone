import 'dart:math' as math;

import 'package:flutter/painting.dart';

/// Brand colours of the Nkenten mark and the AutoCare Kente Wheel.
///
/// These come from the logo pack, not the app's teal UI palette, because the
/// launch screen and app icon carry the company mark.
class KenteColors {
  const KenteColors._();

  static const Color rust = Color(0xFFB65C38);
  static const Color gold = Color(0xFFD7A746);
  static const Color cream = Color(0xFFFBF6EE);
  static const Color ink = Color(0xFF1F1A17);
}

/// Geometry of the Kente Wheel, drawn with plain shapes so it stays sharp at
/// any size and costs almost nothing to paint.
///
/// The wheel is a tyre (with tread grooves) around the woven Nkenten mark.
/// All measurements are in "wheel units": the tyre's outer radius is
/// [outerRadius] units, and [paint] scales them to the requested pixel radius.
class KenteWheel {
  const KenteWheel._();

  // Tyre, in wheel units.
  static const double _tyreRadius = 200;
  static const double _tyreWidth = 42;
  static const double outerRadius = _tyreRadius + _tyreWidth / 2; // 221
  static const double innerRadius = _tyreRadius - _tyreWidth / 2; // 179
  static const int _grooves = 30;

  // Woven mark, in mark units (spans 147 units edge to edge).
  static const double _strand = 21;
  static const double _r = _strand / 2;
  static const double _offset = 14.75;
  static const double _half = 42;
  static const double _gap = 2.3;
  static const double _dotDistance = 62;
  static const double _dotRadius = 11.5;
  static const double _markExtent = _dotDistance + _dotRadius; // 73.5
  static const double _hubSpan = 300; // hub size in wheel units

  /// Paints the wheel centred on the canvas origin.
  ///
  /// [rotation] is in radians. [hubOpacity] fades only the woven mark (used
  /// while zooming through it). [grooveColor] must match whatever is behind
  /// the wheel's outer edge, since the grooves are drawn on top of the tyre.
  static void paint(
    Canvas canvas, {
    required double radius,
    required Color tyreColor,
    required Color grooveColor,
    double rotation = 0,
    double hubOpacity = 1,
    double hubScale = 1,
  }) {
    final scale = radius / outerRadius;
    canvas
      ..save()
      ..scale(scale)
      ..rotate(rotation);

    // Tyre.
    canvas.drawCircle(
      Offset.zero,
      _tyreRadius,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = _tyreWidth
        ..color = tyreColor,
    );

    // Tread grooves: short radial notches on the outer edge.
    final groove = Paint()
      ..strokeWidth = _tyreWidth * 0.2
      ..color = grooveColor;
    const grooveLength = _tyreWidth * 0.42;
    for (var i = 0; i < _grooves; i++) {
      final a = 2 * math.pi * i / _grooves;
      final dir = Offset(math.cos(a), math.sin(a));
      canvas.drawLine(
        dir * (outerRadius - grooveLength),
        dir * (outerRadius + 2),
        groove,
      );
    }

    // Hub: the woven Nkenten mark.
    if (hubOpacity > 0.001) {
      final k = _hubSpan / (2 * _markExtent) * hubScale;
      canvas
        ..save()
        ..scale(k);
      _paintMark(canvas, hubOpacity);
      canvas.restore();
    }

    canvas.restore();
  }

  static void _paintMark(Canvas canvas, double opacity) {
    final rust = Paint()..color = KenteColors.rust.withValues(alpha: opacity);
    final gold = Paint()..color = KenteColors.gold.withValues(alpha: opacity);
    const cut = _r + _gap;

    // Vertical strands (rust). The left one passes under the bottom strand,
    // the right one under the top strand.
    for (final p in const [
      (-_offset, -_half, _offset - cut, true, false),
      (-_offset, _offset + cut, _half, false, true),
      (_offset, -_half, -_offset - cut, true, false),
      (_offset, -_offset + cut, _half, false, true),
    ]) {
      canvas.drawRRect(_vertical(p.$1, p.$2, p.$3, p.$4, p.$5), rust);
    }
    canvas
      ..drawCircle(const Offset(-_offset, -_dotDistance), _dotRadius, rust)
      ..drawCircle(const Offset(_offset, _dotDistance), _dotRadius, rust);

    // Horizontal strands (gold). The top one passes under the left strand,
    // the bottom one under the right strand.
    for (final p in const [
      (-_offset, -_half, -_offset - cut, true, false),
      (-_offset, -_offset + cut, _half, false, true),
      (_offset, -_half, _offset - cut, true, false),
      (_offset, _offset + cut, _half, false, true),
    ]) {
      canvas.drawRRect(_horizontal(p.$1, p.$2, p.$3, p.$4, p.$5), gold);
    }
    canvas
      ..drawCircle(const Offset(_dotDistance, -_offset), _dotRadius, gold)
      ..drawCircle(const Offset(-_dotDistance, _offset), _dotRadius, gold);
  }

  static RRect _vertical(
    double x,
    double top,
    double bottom,
    bool roundTop,
    bool roundBottom,
  ) {
    const round = Radius.circular(_r);
    return RRect.fromLTRBAndCorners(
      x - _r,
      top,
      x + _r,
      bottom,
      topLeft: roundTop ? round : Radius.zero,
      topRight: roundTop ? round : Radius.zero,
      bottomLeft: roundBottom ? round : Radius.zero,
      bottomRight: roundBottom ? round : Radius.zero,
    );
  }

  static RRect _horizontal(
    double y,
    double left,
    double right,
    bool roundLeft,
    bool roundRight,
  ) {
    const round = Radius.circular(_r);
    return RRect.fromLTRBAndCorners(
      left,
      y - _r,
      right,
      y + _r,
      topLeft: roundLeft ? round : Radius.zero,
      bottomLeft: roundLeft ? round : Radius.zero,
      topRight: roundRight ? round : Radius.zero,
      bottomRight: roundRight ? round : Radius.zero,
    );
  }
}
