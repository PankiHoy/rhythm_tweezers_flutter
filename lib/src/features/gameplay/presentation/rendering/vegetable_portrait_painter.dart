import 'dart:math' as math;

import 'package:flutter/rendering.dart';

import 'face_renderer.dart';
import 'garden_assets.dart';
import 'garden_sprite_regions.dart';
import 'stage_geometry.dart';

/// Authored faces a portrait can wear, all taken from the stage's atlas.
enum PortraitExpression {
  /// Resting eyes and moustache.
  calm,

  /// Closed happy eyes and a wide grin.
  happy,

  /// The pluck reaction: wide eyes and an "ooh" mouth.
  surprised,
}

/// Static vegetable portrait for menus: the skin's body and authored face,
/// laid out exactly as on stage, scaled to fit and resting on the bottom.
///
/// [vegetable] counts past the skin's bodies: once every body has been used,
/// the sequence repeats with a hue-shifted body (face untouched), so each
/// level in a long list still gets its own vegetable.
final class VegetablePortraitPainter extends CustomPainter {
  VegetablePortraitPainter({
    required this.art,
    required this.vegetable,
    this.expression = PortraitExpression.calm,
  }) : _face = FaceRenderer(art.features, _paint),
       _bodyPaint = Paint()
         ..filterQuality = FilterQuality.medium
         ..isAntiAlias = true
         ..colorFilter = _variantFilter(vegetable ~/ art.bodies.length);

  final StageArt art;
  final int vegetable;
  final PortraitExpression expression;
  final FaceRenderer _face;
  final Paint _bodyPaint;

  /// Hue turns per repeat of the body list; 0 keeps the authored colours.
  static const _variantHueDegrees = [0.0, 250.0, 70.0, 160.0];

  /// Eye growth shown by the surprised face.
  static const _surprisedPluckCount = 4;

  static final Paint _paint = Paint()
    ..filterQuality = FilterQuality.medium
    ..isAntiAlias = true;

  /// A square virtual stage; only its body layout is used.
  static final StageGeometry _stage = StageGeometry(const Size(1000, 1000));

  static ColorFilter? _variantFilter(int cycle) {
    final degrees = _variantHueDegrees[cycle % _variantHueDegrees.length];
    if (degrees == 0) return null;
    final radians = degrees * math.pi / 180;
    final c = math.cos(radians);
    final s = math.sin(radians);
    // Luminance-preserving hue rotation.
    return ColorFilter.matrix([
      0.213 + c * 0.787 - s * 0.213,
      0.715 - c * 0.715 - s * 0.715,
      0.072 - c * 0.072 + s * 0.928,
      0,
      0,
      0.213 - c * 0.213 + s * 0.143,
      0.715 + c * 0.285 + s * 0.140,
      0.072 - c * 0.072 - s * 0.283,
      0,
      0,
      0.213 - c * 0.213 - s * 0.787,
      0.715 - c * 0.715 + s * 0.715,
      0.072 + c * 0.928 + s * 0.072,
      0,
      0,
      0,
      0,
      0,
      1,
      0,
    ]);
  }

  @override
  void paint(Canvas canvas, Size size) {
    final index = vegetable % art.bodies.length;
    final image = art.bodies[index];
    final imageSize = Size(image.width.toDouble(), image.height.toDouble());
    // The face is laid out on the onion; the body drawn under it keeps its
    // own proportions, and the portrait frames that body.
    final body = _stage.bodyRectFor(imageSize, BodyAtlasLayouts.forBody(index));
    final scale = math.min(size.width / body.width, size.height / body.height);
    final surprised = expression == PortraitExpression.surprised;
    canvas
      ..save()
      ..translate(
        (size.width - body.width * scale) / 2 - body.left * scale,
        size.height - body.bottom * scale,
      )
      ..scale(scale)
      // Stage bodies are cropped flat where they leave the top of the screen;
      // a dome clip turns that edge into a crown for standalone portraits.
      ..clipRRect(
        RRect.fromRectAndCorners(
          body.inflate(2),
          topLeft: Radius.elliptical(body.width / 2, body.height * 0.3),
          topRight: Radius.elliptical(body.width / 2, body.height * 0.3),
        ),
      )
      ..drawImageRect(image, Offset.zero & imageSize, body, _bodyPaint);
    _face.draw(
      canvas,
      _stage,
      smile: expression == PortraitExpression.happy,
      reaction: surprised ? 1 : 0,
      pluckCount: surprised ? _surprisedPluckCount : 0,
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(VegetablePortraitPainter oldDelegate) =>
      oldDelegate.art != art ||
      oldDelegate.vegetable != vegetable ||
      oldDelegate.expression != expression;
}
