import 'package:flutter/material.dart';

import '../theme/app_tokens.dart';
import '../theme/app_typography.dart';
import '../../l10n/l10n.dart';

/// Tag kinds from Figma `7:948` (`Tag`, node `8:1122`).
///
/// Assessed is solid green with a tick; self-reported is dashed grey.
/// They must never look alike.
enum AppTagKind {
  assessed(dashed: false, icon: Icons.check),
  selfReported(dashed: true),
  pending(dashed: true, icon: Icons.schedule),
  demo(dashed: false),
  unavailable(dashed: false),
  suspended(dashed: false);

  const AppTagKind({required this.dashed, this.icon});

  String defaultLabel(AppLocalizations l10n) => switch (this) {
    AppTagKind.assessed => l10n.tagAssessed,
    AppTagKind.selfReported => l10n.tagSelfReported,
    AppTagKind.pending => l10n.tagPending,
    AppTagKind.demo => l10n.tagDemo,
    AppTagKind.unavailable => l10n.tagUnavailable,
    AppTagKind.suspended => l10n.tagSuspended,
  };

  final bool dashed;
  final IconData? icon;

  Color color(AutoCareColors c) => switch (this) {
    AppTagKind.assessed => c.ok,
    AppTagKind.selfReported => c.muted,
    AppTagKind.pending => c.warn,
    AppTagKind.demo => c.accent,
    AppTagKind.unavailable || AppTagKind.suspended => c.overdue,
  };
}

class AppTag extends StatelessWidget {
  const AppTag({super.key, required this.kind, this.label});

  final AppTagKind kind;
  final String? label;

  @override
  Widget build(BuildContext context) {
    final color = kind.color(context.colors);
    final child = Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (kind.icon != null) ...[
            Icon(kind.icon, size: 14, color: color),
            const SizedBox(width: 4),
          ],
          Text(
            label ?? kind.defaultLabel(context.l10n),
            style: AppTypography.caption(color),
          ),
        ],
      ),
    );

    if (kind.dashed) {
      return CustomPaint(
        painter: _DashedRoundedRectPainter(
          color: color,
          radius: AppRadii.tag,
          strokeWidth: 1.2,
        ),
        child: child,
      );
    }

    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(AppRadii.tag),
        border: Border.all(color: color, width: 1.2),
      ),
      child: child,
    );
  }
}

class _DashedRoundedRectPainter extends CustomPainter {
  const _DashedRoundedRectPainter({
    required this.color,
    required this.radius,
    required this.strokeWidth,
  });

  final Color color;
  final double radius;
  final double strokeWidth;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = strokeWidth
      ..style = PaintingStyle.stroke;

    final rect = Offset.zero & size;
    final rrect = RRect.fromRectAndRadius(
      rect.deflate(strokeWidth / 2),
      Radius.circular(radius),
    );
    final path = Path()..addRRect(rrect);

    const dashLength = 4.0;
    const gapLength = 3.0;
    for (final metric in path.computeMetrics()) {
      var distance = 0.0;
      while (distance < metric.length) {
        final end = (distance + dashLength).clamp(0.0, metric.length);
        canvas.drawPath(metric.extractPath(distance, end), paint);
        distance += dashLength + gapLength;
      }
    }
  }

  @override
  bool shouldRepaint(_DashedRoundedRectPainter oldDelegate) {
    return oldDelegate.color != color ||
        oldDelegate.radius != radius ||
        oldDelegate.strokeWidth != strokeWidth;
  }
}
