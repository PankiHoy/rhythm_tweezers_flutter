import 'dart:ui';

import '../../../levels/domain/rhythm_chart.dart';
import '../stage/pluck_effect_event.dart';
import '../stage/stage_scene_view.dart';
import 'garden_sprite_regions.dart';
import 'pincer_entrance.dart';
import 'sprite_drawing.dart';
import 'stage_geometry.dart';

/// Draws the pincer travelling along the beard and the one-frame burst of a
/// pluck.
final class TweezersRenderer {
  const TweezersRenderer(this._atlas, this._paint);

  final Image _atlas;
  final Paint _paint;

  /// [effect] is drawn only on the frame it was captured for.
  void draw(
    Canvas canvas,
    StageGeometry geometry,
    StageSceneView scene,
    RhythmSection section, {
    required PluckEffectEvent? effect,
  }) {
    final pose =
        PincerEntrance.poseAt(geometry, section, scene.pincerBeat) ??
        travelPose(geometry, section, scene);
    final height = geometry.pincerHeight;
    if (effect != null && effect.cue.sectionIndex == section.index) {
      _drawPluckEffect(canvas, geometry, section, effect, pincerHeight: height);
    }
    drawOrientedSprite(
      canvas,
      _atlas,
      scene.pincerClosed
          ? HairAtlasRegions.closedPincer
          : HairAtlasRegions.openPincer,
      _paint,
      // A tap jabs the tips in towards the vegetable.
      anchor:
          pose.jaw -
          pose.direction * geometry.pincerLungeDistance * scene.pincerLunge,
      direction: pose.direction,
      height: height,
    );
  }

  /// Along the beard once the response has begun: the tips at the tip of the
  /// hair the tweezers have reached, pulled out with a curly hair.
  static PincerPose travelPose(
    StageGeometry geometry,
    RhythmSection section,
    StageSceneView scene,
  ) {
    final placement = geometry.placementAt(
      section.visualProgressAtBeat(scene.pincerBeat),
    );
    return PincerPose(
      jaw:
          placement.tip +
          placement.direction *
              geometry.longHairPullDistance *
              scene.longPullProgress,
      direction: placement.direction,
    );
  }

  void _drawPluckEffect(
    Canvas canvas,
    StageGeometry geometry,
    RhythmSection section,
    PluckEffectEvent effect, {
    required double pincerHeight,
  }) {
    final jawPlacement = geometry.placementAt(
      section.visualProgressAtBeat(effect.jawBeat),
    );
    final direction = jawPlacement.direction;
    final jaw =
        jawPlacement.tip +
        direction * geometry.longHairPullDistance * effect.pullProgress;
    final root = geometry.placementForCue(effect.cue, section).anchor;
    final scale = pincerHeight / HairAtlasRegions.closedPincer.height;

    // Authored motion lines sit behind the pincer handle.
    _drawFromOrigin(
      canvas,
      HairAtlasRegions.pluckLines,
      origin: jaw + direction * (pincerHeight + 4 * scale),
      direction: direction,
      scale: scale,
      extendsForward: true,
    );

    // One burst belongs to the jaws, where the detached hair is gripped.
    _drawFromOrigin(
      canvas,
      HairAtlasRegions.pluckBurst,
      origin: jaw - direction * (2 * scale),
      direction: direction,
      scale: scale,
    );

    // The second burst and dot are anchored to the follicle on the head.
    _drawFromOrigin(
      canvas,
      HairAtlasRegions.pluckRays,
      origin: root,
      direction: direction,
      scale: scale,
    );
    final dotSize = 10 * scale;
    canvas.drawImageRect(
      _atlas,
      HairAtlasRegions.follicle,
      Rect.fromCenter(center: root, width: dotSize, height: dotSize),
      _paint,
    );
  }

  void _drawFromOrigin(
    Canvas canvas,
    Rect source, {
    required Offset origin,
    required Offset direction,
    required double scale,
    bool extendsForward = false,
  }) {
    final width = source.width * scale;
    final height = source.height * scale;
    canvas.save();
    canvas.translate(origin.dx, origin.dy);
    canvas.rotate(spriteRotationFor(direction));
    canvas.drawImageRect(
      _atlas,
      source,
      Rect.fromLTWH(-width / 2, extendsForward ? 0 : -height, width, height),
      _paint,
    );
    canvas.restore();
  }
}
