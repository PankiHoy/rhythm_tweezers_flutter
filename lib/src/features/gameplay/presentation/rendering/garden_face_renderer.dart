part of 'garden_painter.dart';

extension _GardenFaceRenderer on GardenPainter {
  void _drawFace(
    Canvas canvas,
    _StageGeometry geometry, {
    required bool smile,
    required double reaction,
    required int pluckCount,
  }) {
    if (smile) {
      _drawMoustache(
        canvas,
        geometry,
        y: 493,
        leftX: 219,
        rightX: 694,
        scaleX: 0.99,
        scaleY: 0.91,
      );
      _drawFeature(
        canvas,
        geometry,
        _happyLowerFace,
        const Offset(452, 636),
        scaleX: 0.9,
        scaleY: 0.92,
      );
      _drawNose(canvas, geometry, y: 464);
      _drawFeature(
        canvas,
        geometry,
        _closedEye,
        const Offset(272, 344),
        scaleX: 0.94,
        scaleY: 0.94,
        flipX: true,
      );
      _drawFeature(
        canvas,
        geometry,
        _closedEye,
        const Offset(640, 344),
        scaleX: 0.94,
        scaleY: 0.94,
      );
      return;
    }

    final reacting = reaction > 0;
    _drawMoustache(canvas, geometry, y: reacting ? 519 : 524);
    _drawFeature(
      canvas,
      geometry,
      reacting ? _pluckLowerFace : _neutralLowerFace,
      reacting ? const Offset(456, 548) : const Offset(456, 608),
      scaleX: reacting ? 0.71 : 0.98,
      scaleY: reacting ? 0.77 : 0.97,
    );
    _drawNose(canvas, geometry, y: reacting ? 454 : 464);

    final eyeIndex = (6 + pluckCount).clamp(6, _eyeFrames.length - 1);
    final eye = _eyeFrames[eyeIndex];
    _drawFeature(canvas, geometry, eye, const Offset(266, 319));
    _drawFeature(canvas, geometry, eye, const Offset(646, 319), flipX: true);

    if (reacting) {
      _drawFeature(
        canvas,
        geometry,
        _pluckChin,
        const Offset(456, 660),
        scaleX: 0.9,
        scaleY: 0.9,
      );
    }
  }

  void _drawMoustache(
    Canvas canvas,
    _StageGeometry geometry, {
    required double y,
    double leftX = 213,
    double rightX = 700,
    double scaleX = 0.96,
    double scaleY = 0.96,
  }) {
    _drawFeature(
      canvas,
      geometry,
      _mustache,
      Offset(leftX, y),
      scaleX: scaleX,
      scaleY: scaleY,
      flipX: true,
      rotation: -0.07,
    );
    _drawFeature(
      canvas,
      geometry,
      _mustache,
      Offset(rightX, y),
      scaleX: scaleX,
      scaleY: scaleY,
      rotation: 0.07,
    );
  }

  void _drawNose(Canvas canvas, _StageGeometry geometry, {required double y}) {
    _drawFeature(
      canvas,
      geometry,
      _noseLeft,
      Offset(382, y),
      scaleX: 0.94,
      scaleY: 0.94,
    );
    _drawFeature(
      canvas,
      geometry,
      _noseRight,
      Offset(530, y),
      scaleX: 0.94,
      scaleY: 0.94,
    );
  }

  void _drawFeature(
    Canvas canvas,
    _StageGeometry geometry,
    Rect source,
    Offset bodySourceCenter, {
    double scaleX = 1,
    double scaleY = 1,
    bool flipX = false,
    double rotation = 0,
  }) {
    final center = geometry.bodySourcePoint(
      bodySourceCenter + _faceSourceOffset,
    );
    final width = source.width * geometry.bodyScale * scaleX;
    final height = source.height * geometry.bodyScale * scaleY;
    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.rotate(rotation);
    if (flipX) canvas.scale(-1, 1);
    canvas.drawImageRect(
      assets.features,
      source,
      Rect.fromCenter(center: Offset.zero, width: width, height: height),
      _spritePaint,
    );
    canvas.restore();
  }
}
