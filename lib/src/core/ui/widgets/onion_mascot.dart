import 'package:flutter/material.dart';

/// Original vector mascot used by menus and the gameplay HUD.
///
/// It is brand-owned art, independent from the replaceable gameplay skin,
/// and is rasterized once inside its own repaint boundary.
final class OnionMascot extends StatelessWidget {
  const OnionMascot({
    super.key,
    required this.size,
    this.bulb = onionMascotBulb,
    this.halo,
  });

  final double size;
  final Color bulb;

  /// Optional sticker outline drawn around the whole silhouette.
  final Color? halo;

  @override
  Widget build(BuildContext context) => RepaintBoundary(
    child: CustomPaint(
      size: Size.square(size),
      painter: _OnionPainter(bulb: bulb, halo: halo),
    ),
  );
}

/// Default bulb colour of the mascot.
const onionMascotBulb = Color(0xFFFBE1AE);

/// Paints the mascot into a square of [size] at the canvas origin.
///
/// Shared by the widget and the app-icon generator so both stay identical.
void paintOnionMascot(
  Canvas canvas,
  Size size, {
  Color bulb = onionMascotBulb,
  Color? halo,
}) {
  canvas.save();
  _OnionPainter(bulb: bulb, halo: halo).paint(canvas, size);
  canvas.restore();
}

final class _OnionPainter extends CustomPainter {
  _OnionPainter({required this.bulb, required this.halo});

  final Color bulb;
  final Color? halo;

  static const _ink = Color(0xFF5B3419);
  static const _leaf = Color(0xFF6CC04A);
  static const _leafDark = Color(0xFF3F8A2C);
  static const _blush = Color(0x66FF7C9C);

  @override
  void paint(Canvas canvas, Size size) {
    final scale = size.shortestSide / 100;
    canvas.scale(scale);

    final leaves = Path()
      ..moveTo(49, 24)
      ..cubicTo(40, 18, 33, 8, 38, 1)
      ..cubicTo(46, 6, 50, 14, 51, 23)
      ..moveTo(51, 24)
      ..cubicTo(54, 14, 60, 6, 68, 5)
      ..cubicTo(68, 13, 60, 21, 53, 25);
    final bulbPath = Path()
      ..moveTo(50, 18)
      ..cubicTo(62, 31, 94, 36, 92, 60)
      ..cubicTo(90, 82, 70, 91, 50, 91)
      ..cubicTo(30, 91, 10, 82, 8, 60)
      ..cubicTo(6, 36, 38, 31, 50, 18)
      ..close();
    final roots = Path()
      ..moveTo(46, 90)
      ..lineTo(42, 98)
      ..moveTo(50, 91)
      ..lineTo(50, 99)
      ..moveTo(54, 90)
      ..lineTo(58, 98);

    final haloColor = halo;
    if (haloColor != null) {
      final haloPaint = Paint()
        ..color = haloColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = 10
        ..strokeJoin = StrokeJoin.round
        ..strokeCap = StrokeCap.round;
      canvas
        ..drawPath(leaves, haloPaint)
        ..drawPath(bulbPath, haloPaint)
        ..drawPath(roots, haloPaint)
        ..drawPath(bulbPath, Paint()..color = haloColor);
    }

    final outline = Paint()
      ..color = _ink
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.2
      ..strokeJoin = StrokeJoin.round
      ..strokeCap = StrokeCap.round;

    canvas
      ..drawPath(leaves, Paint()..color = _leaf)
      ..drawPath(
        leaves,
        Paint()
          ..color = _leafDark
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.6
          ..strokeJoin = StrokeJoin.round,
      )
      ..drawPath(roots, outline);

    canvas.drawPath(
      bulbPath,
      Paint()
        ..shader = RadialGradient(
          center: const Alignment(-0.3, -0.4),
          radius: 0.9,
          colors: [Color.lerp(bulb, Colors.white, 0.45)!, bulb],
        ).createShader(const Rect.fromLTWH(8, 18, 84, 73)),
    );

    canvas
      ..save()
      ..clipPath(bulbPath);
    final stripe = Paint()
      ..color = Color.lerp(bulb, const Color(0xFFE09A4A), 0.45)!
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.4
      ..strokeCap = StrokeCap.round;
    // Meridians bow outward from the tip, following the bulb.
    for (final (control, bottom) in const [
      (16.0, 34.0),
      (84.0, 66.0),
      (50.0, 50.0),
    ]) {
      canvas.drawPath(
        Path()
          ..moveTo(50, 20)
          ..quadraticBezierTo(control, 52, bottom, 92),
        stripe,
      );
    }
    canvas
      ..restore()
      ..drawPath(bulbPath, outline);

    final face = Paint()..color = _ink;
    canvas
      ..drawCircle(const Offset(28, 66), 5.5, Paint()..color = _blush)
      ..drawCircle(const Offset(72, 66), 5.5, Paint()..color = _blush)
      ..drawOval(
        Rect.fromCenter(center: const Offset(38, 58), width: 6.5, height: 9),
        face,
      )
      ..drawOval(
        Rect.fromCenter(center: const Offset(62, 58), width: 6.5, height: 9),
        face,
      )
      ..drawArc(
        Rect.fromCenter(center: const Offset(50, 66), width: 16, height: 11),
        0.2,
        2.74,
        false,
        outline,
      );
  }

  @override
  bool shouldRepaint(_OnionPainter oldDelegate) =>
      oldDelegate.bulb != bulb || oldDelegate.halo != halo;
}
