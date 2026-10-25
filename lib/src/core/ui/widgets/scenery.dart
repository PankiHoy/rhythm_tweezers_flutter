import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../theme/rhythm_theme.dart';

/// Title-card sky: a gradient with puffy clouds, painted once per size.
final class SkyBackdrop extends StatelessWidget {
  const SkyBackdrop({super.key});

  @override
  Widget build(BuildContext context) {
    final palette = RhythmPalette.of(context);
    return RepaintBoundary(
      child: CustomPaint(
        painter: _SkyPainter(
          top: palette.skyTop,
          bottom: palette.skyBottom,
          cloud: palette.cloud,
        ),
        size: Size.infinite,
      ),
    );
  }
}

final class _SkyPainter extends CustomPainter {
  const _SkyPainter({
    required this.top,
    required this.bottom,
    required this.cloud,
  });

  final Color top;
  final Color bottom;
  final Color cloud;

  /// Cloud centres and scales in unit space.
  static const _clouds = [
    (0.12, 0.72, 0.9),
    (0.38, 0.2, 0.6),
    (0.62, 0.55, 0.75),
    (0.9, 0.18, 1.0),
  ];

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    canvas.drawRect(
      rect,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [top, bottom],
        ).createShader(rect),
    );
    final unit = size.shortestSide * 0.16;
    for (final (x, y, scale) in _clouds) {
      paintCloud(
        canvas,
        Offset(x * size.width, y * size.height),
        unit * scale,
        cloud,
      );
    }
  }

  @override
  bool shouldRepaint(_SkyPainter oldDelegate) =>
      oldDelegate.top != top ||
      oldDelegate.bottom != bottom ||
      oldDelegate.cloud != cloud;
}

/// A flat-bottomed puff of overlapping circles with a soft underside.
void paintCloud(Canvas canvas, Offset center, double unit, Color color) {
  const puffs = [
    (-1.1, 0.15, 0.62),
    (-0.45, -0.25, 0.85),
    (0.35, -0.35, 0.95),
    (1.05, 0.05, 0.7),
    (0.0, 0.25, 0.8),
  ];
  final shade = Paint()
    ..color = Color.lerp(color, const Color(0xFF9FC8E8), 0.35)!;
  final fill = Paint()..color = color;
  for (final (dx, dy, r) in puffs) {
    canvas.drawCircle(
      center + Offset(dx * unit, dy * unit + unit * 0.12),
      r * unit,
      shade,
    );
  }
  for (final (dx, dy, r) in puffs) {
    canvas.drawCircle(center + Offset(dx * unit, dy * unit), r * unit, fill);
  }
}

/// Rolling hill with a garden bed across the bottom of the title card.
///
/// [soilTop] is where the vegetables should stand, in local coordinates, so
/// callers can place them between [GardenHill.back] and [GardenHill.front].
final class GardenHill extends StatelessWidget {
  const GardenHill.back({super.key}) : _front = false;
  const GardenHill.front({super.key}) : _front = true;

  final bool _front;

  /// Fraction of the height where the bed's front lip sits.
  static const soilLip = 0.78;

  @override
  Widget build(BuildContext context) {
    final palette = RhythmPalette.of(context);
    return RepaintBoundary(
      child: CustomPaint(
        size: Size.infinite,
        painter: _HillPainter(palette: palette, front: _front),
      ),
    );
  }
}

final class _HillPainter extends CustomPainter {
  const _HillPainter({required this.palette, required this.front});

  final RhythmPalette palette;
  final bool front;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final ink = Paint()
      ..color = palette.ink
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4
      ..strokeJoin = StrokeJoin.round;
    if (!front) {
      final hill = Path()
        ..moveTo(0, h * 0.72)
        ..quadraticBezierTo(w * 0.28, h * 0.52, w * 0.55, h * 0.64)
        ..quadraticBezierTo(w * 0.8, h * 0.74, w, h * 0.6)
        ..lineTo(w, h)
        ..lineTo(0, h)
        ..close();
      canvas
        ..drawPath(hill, Paint()..color = palette.hill)
        ..drawPath(hill, ink);
      final bed = Rect.fromLTRB(w * 0.46, h * 0.69, w * 0.98, h * 0.84);
      canvas.drawRRect(
        RRect.fromRectAndRadius(bed, Radius.circular(h * 0.05)),
        Paint()..color = palette.soilShade,
      );
      return;
    }
    // Front lip of the bed and the grass that hides the vegetables' roots.
    final lip = Rect.fromLTRB(
      w * 0.46,
      h * GardenHill.soilLip,
      w * 0.98,
      h * 0.9,
    );
    final lipShape = RRect.fromRectAndRadius(lip, Radius.circular(h * 0.04));
    canvas
      ..drawRRect(lipShape, Paint()..color = palette.soil)
      ..drawRRect(lipShape, ink);
    final grass = Path()..moveTo(0, h * 0.9);
    for (var index = 0; index <= 24; index++) {
      final x = w * index / 24;
      grass
        ..lineTo(x - w / 96, h * 0.9)
        ..lineTo(x, h * (0.86 + 0.02 * math.sin(index * 1.7)));
    }
    grass
      ..lineTo(w, h)
      ..lineTo(0, h)
      ..close();
    canvas
      ..drawPath(grass, Paint()..color = palette.hillShade)
      ..drawPath(grass, ink);
  }

  @override
  bool shouldRepaint(_HillPainter oldDelegate) =>
      oldDelegate.palette != palette || oldDelegate.front != front;
}

/// Diagonal game-select stripes with a dotted band, painted once.
final class StripeBackdrop extends StatelessWidget {
  const StripeBackdrop({super.key});

  @override
  Widget build(BuildContext context) {
    final palette = RhythmPalette.of(context);
    return RepaintBoundary(
      child: CustomPaint(
        size: Size.infinite,
        painter: _StripePainter(
          light: palette.stripeLight,
          dark: palette.stripeDark,
          dot: palette.surface.withValues(alpha: 0.45),
        ),
      ),
    );
  }
}

final class _StripePainter extends CustomPainter {
  const _StripePainter({
    required this.light,
    required this.dark,
    required this.dot,
  });

  final Color light;
  final Color dark;
  final Color dot;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(Offset.zero & size, Paint()..color = light);
    final band = size.shortestSide * 0.11;
    final stripe = Paint()..color = dark;
    for (var x = -size.height; x < size.width + size.height; x += band * 2) {
      canvas.drawPath(
        Path()
          ..moveTo(x, 0)
          ..lineTo(x + band, 0)
          ..lineTo(x + band + size.height, size.height)
          ..lineTo(x + size.height, size.height)
          ..close(),
        stripe,
      );
    }
    final dots = Paint()..color = dot;
    final spacing = band * 0.55;
    final y0 = size.height * 0.86;
    for (var row = 0; row < 3; row++) {
      for (
        var x = (row.isOdd ? spacing / 2 : 0.0);
        x < size.width;
        x += spacing
      ) {
        canvas.drawCircle(
          Offset(x, y0 + row * spacing * 0.8),
          spacing * 0.18,
          dots,
        );
      }
    }
  }

  @override
  bool shouldRepaint(_StripePainter oldDelegate) =>
      oldDelegate.light != light ||
      oldDelegate.dark != dark ||
      oldDelegate.dot != dot;
}
