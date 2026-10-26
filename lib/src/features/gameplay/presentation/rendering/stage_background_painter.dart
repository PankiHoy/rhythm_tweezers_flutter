import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';

import 'garden_sprite_regions.dart';

/// The stage background as the reference game shows it: the art fills the
/// screen's height, centred, so its pattern keeps its size against the
/// vegetable. Wider screens continue the pattern at the sides with copies
/// shifted by whole pattern repeats, which never show the top glow twice.
///
/// It depends only on the image and the canvas size, so it paints once per
/// layout behind a repaint boundary.
final class StageBackgroundPainter extends CustomPainter {
  const StageBackgroundPainter(this.image);

  final ui.Image image;

  static final Paint _paint = Paint()..filterQuality = FilterQuality.medium;

  @override
  void paint(Canvas canvas, Size size) {
    for (final tile in tilesFor(size)) {
      canvas.drawImageRect(image, BackgroundAtlasLayout.art, tile, _paint);
    }
  }

  /// Where the art is drawn, in painting order: side copies first, so the
  /// centred art (and its glow) covers their overlap, then the art itself.
  static List<Rect> tilesFor(Size size) {
    const art = BackgroundAtlasLayout.art;
    final scale = size.height / art.height;
    final width = art.width * scale;
    final repeat = BackgroundAtlasLayout.patternRepeat * scale;
    final left = (size.width - width) / 2;
    Rect at(double x) => Rect.fromLTWH(x, 0, width, size.height);
    return [
      for (var copy = left - repeat; copy + repeat > 0; copy -= repeat)
        at(copy),
      for (
        var copy = left + repeat;
        copy - repeat + width < size.width;
        copy += repeat
      )
        at(copy),
      at(left),
    ];
  }

  @override
  bool shouldRepaint(StageBackgroundPainter oldDelegate) =>
      oldDelegate.image != image;
}
