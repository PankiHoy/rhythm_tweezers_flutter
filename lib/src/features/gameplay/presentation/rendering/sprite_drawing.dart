import 'dart:math' as math;
import 'dart:ui';

/// Canvas rotation that makes a sprite's +Y axis follow [direction].
double spriteRotationFor(Offset direction) =>
    math.atan2(direction.dy, direction.dx) - math.pi / 2;

/// Draws [source] with its top centre on [anchor], extending [height] along
/// [direction] and keeping the sprite's aspect ratio.
void drawOrientedSprite(
  Canvas canvas,
  Image atlas,
  Rect source,
  Paint paint, {
  required Offset anchor,
  required Offset direction,
  required double height,
  bool flipX = false,
}) {
  final width = source.width / source.height * height;
  canvas.save();
  canvas.translate(anchor.dx, anchor.dy);
  canvas.rotate(spriteRotationFor(direction));
  if (flipX) canvas.scale(-1, 1);
  canvas.drawImageRect(
    atlas,
    source,
    Rect.fromLTWH(-width / 2, 0, width, height),
    paint,
  );
  canvas.restore();
}
