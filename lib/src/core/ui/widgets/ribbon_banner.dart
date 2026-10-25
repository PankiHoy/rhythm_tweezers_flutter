import 'package:flutter/material.dart';

import '../theme/rhythm_theme.dart';
import 'outlined_text.dart';

/// Swallow-tailed ribbon with a chunky headline, as on game-select screens.
final class RibbonBanner extends StatelessWidget {
  const RibbonBanner({super.key, required this.label, this.fontSize = 34});

  final String label;
  final double fontSize;

  @override
  Widget build(BuildContext context) {
    final palette = RhythmPalette.of(context);
    return Transform.rotate(
      angle: -0.03,
      child: CustomPaint(
        painter: _RibbonPainter(
          fill: palette.ribbon,
          shade: palette.ribbonShade,
          ink: palette.ink,
        ),
        child: Padding(
          padding: EdgeInsets.symmetric(
            horizontal: fontSize * 1.5,
            vertical: fontSize * 0.28,
          ),
          child: OutlinedText(
            label,
            style: RhythmType.display(fontSize),
            fill: palette.surface,
            stroke: palette.ink,
            strokeWidth: fontSize * 0.18,
          ),
        ),
      ),
    );
  }
}

final class _RibbonPainter extends CustomPainter {
  const _RibbonPainter({
    required this.fill,
    required this.shade,
    required this.ink,
  });

  final Color fill;
  final Color shade;
  final Color ink;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final tail = h * 0.55;
    final outline = Paint()
      ..color = ink
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.5
      ..strokeJoin = StrokeJoin.round;
    // Folded tails sit a little lower, behind the band.
    for (final flip in [false, true]) {
      final x0 = flip ? w - tail * 0.2 : tail * 0.2;
      final dir = flip ? 1.0 : -1.0;
      final path = Path()
        ..moveTo(x0, h * 0.25)
        ..lineTo(x0 + dir * tail, h * 0.25)
        ..lineTo(x0 + dir * tail * 0.6, h * 0.72)
        ..lineTo(x0 + dir * tail, h * 1.2)
        ..lineTo(x0, h * 1.2)
        ..close();
      canvas
        ..drawPath(path, Paint()..color = shade)
        ..drawPath(path, outline);
    }
    final band = RRect.fromRectAndRadius(
      Rect.fromLTWH(tail * 0.2, 0, w - tail * 0.4, h),
      Radius.circular(h * 0.18),
    );
    canvas
      ..drawRRect(band, Paint()..color = fill)
      ..drawRRect(band, outline);
  }

  @override
  bool shouldRepaint(_RibbonPainter oldDelegate) =>
      oldDelegate.fill != fill ||
      oldDelegate.shade != shade ||
      oldDelegate.ink != ink;
}
