import 'package:flutter/material.dart';

/// Chunky title text with an inner stroke and an optional outer halo.
///
/// Layout happens only when the widget rebuilds; it is meant for titles,
/// counters, and stamps that change a handful of times per screen.
final class OutlinedText extends StatelessWidget {
  const OutlinedText(
    this.text, {
    super.key,
    required this.style,
    required this.fill,
    required this.stroke,
    this.strokeWidth = 6,
    this.halo,
    this.haloWidth = 6,
    this.textAlign = TextAlign.start,
  });

  final String text;
  final TextStyle style;
  final Color fill;
  final Color stroke;
  final double strokeWidth;
  final Color? halo;
  final double haloWidth;
  final TextAlign textAlign;

  @override
  Widget build(BuildContext context) {
    final haloColor = halo;
    return Stack(
      children: [
        if (haloColor != null)
          _layer(_strokePaint(haloColor, strokeWidth + haloWidth * 2)),
        _layer(_strokePaint(stroke, strokeWidth)),
        Text(
          text,
          textAlign: textAlign,
          style: style.copyWith(color: fill),
        ),
      ],
    );
  }

  Widget _layer(Paint paint) => ExcludeSemantics(
    child: Text(
      text,
      textAlign: textAlign,
      style: style.copyWith(foreground: paint),
    ),
  );

  static Paint _strokePaint(Color color, double width) => Paint()
    ..style = PaintingStyle.stroke
    ..strokeWidth = width
    ..strokeJoin = StrokeJoin.round
    ..color = color;
}
