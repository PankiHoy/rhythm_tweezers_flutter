import 'dart:math' as math;

import 'package:flutter/material.dart';

/// Silhouettes an iris wipe can close and open through.
enum WipeShape {
  circle(1.0),
  star(2.3),
  heart(1.55),
  onion(1.45);

  const WipeShape(this.coverScale);

  /// How much larger than the half-diagonal the unit shape must grow before
  /// its narrowest part clears the screen corners.
  final double coverScale;

  static WipeShape random([math.Random? random]) =>
      values[(random ?? math.Random()).nextInt(values.length)];
}

/// Iris wipe for route transitions: the shape shrinks over the outgoing page
/// to a solid colour, holds briefly, then grows to reveal the incoming page.
/// Played in reverse on pop.
///
/// The incoming page stays mounted the whole time (hidden by opacity during
/// the closing half) so its state is created once and can load behind the
/// cover. Per frame only the cover painter repaints.
final class WipeTransition extends StatelessWidget {
  const WipeTransition({
    super.key,
    required this.animation,
    required this.shape,
    required this.child,
    this.color = const Color(0xFF171218),
  });

  static const _closeEnd = 0.42;
  static const _openStart = 0.58;

  final Animation<double> animation;
  final WipeShape shape;
  final Color color;
  final Widget child;

  @override
  Widget build(BuildContext context) => Stack(
    fit: StackFit.expand,
    children: [
      AnimatedBuilder(
        animation: animation,
        child: child,
        builder: (context, child) => Opacity(
          opacity: animation.value < WipeCover.covered ? 0 : 1,
          child: child,
        ),
      ),
      WipeCover(animation: animation, shape: shape, color: color),
    ],
  );

  /// Visible fraction of the hole for transition progress [t] (1 = no cover).
  @visibleForTesting
  static double apertureAt(double t) {
    if (t <= _closeEnd) {
      return 1 - Curves.easeInCubic.transform(t / _closeEnd);
    }
    if (t < _openStart) return 0;
    return Curves.easeOutCubic.transform((t - _openStart) / (1 - _openStart));
  }
}

/// The iris cover on its own, for wiping over a screen that stays in place:
/// closed at the midpoint of [animation], so content can be swapped there.
final class WipeCover extends StatelessWidget {
  const WipeCover({
    super.key,
    required this.animation,
    required this.shape,
    this.color = const Color(0xFF171218),
  });

  /// Progress at which the screen is fully covered.
  static const covered =
      (WipeTransition._closeEnd + WipeTransition._openStart) / 2;

  final Animation<double> animation;
  final WipeShape shape;
  final Color color;

  @override
  Widget build(BuildContext context) => IgnorePointer(
    child: RepaintBoundary(
      child: CustomPaint(
        painter: _WipePainter(animation, shape: shape, color: color),
      ),
    ),
  );
}

final class _WipePainter extends CustomPainter {
  _WipePainter(this.animation, {required this.shape, required this.color})
    : super(repaint: animation);

  final Animation<double> animation;
  final WipeShape shape;
  final Color color;

  static final Map<WipeShape, Path> _unitShapes = {
    for (final shape in WipeShape.values) shape: _unitPath(shape),
  };

  @override
  void paint(Canvas canvas, Size size) {
    final aperture = WipeTransition.apertureAt(animation.value);
    if (aperture >= 1) return;
    final paint = Paint()..color = color;
    final screen = Offset.zero & size;
    if (aperture <= 0) {
      canvas.drawRect(screen, paint);
      return;
    }
    final center = screen.center;
    final radius = aperture * shape.coverScale * size.longestSide * 0.62;
    final hole = _unitShapes[shape]!.transform(
      (Matrix4.identity()
            ..translateByDouble(center.dx, center.dy, 0, 1)
            ..scaleByDouble(radius, radius, 1, 1))
          .storage,
    );
    // Even-odd fill punches the hole without a per-frame boolean path op.
    canvas.drawPath(
      Path()
        ..fillType = PathFillType.evenOdd
        ..addRect(screen)
        ..addPath(hole, Offset.zero),
      paint,
    );
  }

  @override
  bool shouldRepaint(_WipePainter oldDelegate) =>
      oldDelegate.animation != animation ||
      oldDelegate.shape != shape ||
      oldDelegate.color != color;

  /// Shapes centred on the origin with a radius of about one.
  static Path _unitPath(WipeShape shape) => switch (shape) {
    WipeShape.circle =>
      Path()..addOval(Rect.fromCircle(center: Offset.zero, radius: 1)),
    WipeShape.star => _star(),
    WipeShape.heart =>
      Path()
        ..moveTo(0, 0.95)
        ..cubicTo(-0.25, 0.7, -1, 0.25, -1, -0.28)
        ..cubicTo(-1, -0.72, -0.55, -0.98, -0.2, -0.86)
        ..cubicTo(-0.08, -0.82, 0, -0.72, 0, -0.62)
        ..cubicTo(0, -0.72, 0.08, -0.82, 0.2, -0.86)
        ..cubicTo(0.55, -0.98, 1, -0.72, 1, -0.28)
        ..cubicTo(1, 0.25, 0.25, 0.7, 0, 0.95)
        ..close(),
    // The mascot's bulb, with its tip up.
    WipeShape.onion =>
      Path()
        ..moveTo(0, -1)
        ..cubicTo(0.3, -0.66, 1.05, -0.52, 1, 0.08)
        ..cubicTo(0.96, 0.6, 0.48, 0.86, 0, 0.86)
        ..cubicTo(-0.48, 0.86, -0.96, 0.6, -1, 0.08)
        ..cubicTo(-1.05, -0.52, -0.3, -0.66, 0, -1)
        ..close(),
  };

  static Path _star() {
    final path = Path();
    for (var index = 0; index < 10; index++) {
      final radius = index.isEven ? 1.0 : 0.46;
      final angle = -math.pi / 2 + index * math.pi / 5;
      final point = Offset(math.cos(angle), math.sin(angle)) * radius;
      if (index == 0) {
        path.moveTo(point.dx, point.dy);
      } else {
        path.lineTo(point.dx, point.dy);
      }
    }
    return path..close();
  }
}
