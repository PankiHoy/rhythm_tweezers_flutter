import 'dart:ui';

import 'package:flutter/animation.dart';

import '../../../levels/domain/rhythm_chart.dart';
import '../../domain/game_session.dart';
import '../stage/stage_scene_view.dart';
import 'curly_hair_shape.dart';
import 'garden_sprite_regions.dart';
import 'sprite_drawing.dart';
import 'stage_geometry.dart';

/// Draws one hair in whatever state its cue is in: growing, held, plucked
/// and falling, or snapped in half by a near hit.
final class HairRenderer {
  const HairRenderer(this._atlas, this._paint);

  /// Beats a hair takes to grow to full length.
  static const _growBeats = 0.34;
  static const _follicleDiameter = 4.4;
  static const _shortFall = _Fall(
    duration: Duration(milliseconds: 540),
    drift: 34,
    drop: 16,
    gravity: 170,
    spin: 1.1,
  );
  static const _curlyFall = _Fall(
    duration: Duration(milliseconds: 620),
    drift: 42,
    drop: 18,
    gravity: 190,
    spin: 1.35,
  );

  final Image _atlas;
  final Paint _paint;

  void draw(
    Canvas canvas,
    StageGeometry geometry,
    StageSceneView scene,
    RhythmSection section,
    CueRuntime runtime,
  ) {
    final cue = runtime.cue;
    final growProgress = ((scene.beat - cue.growBeat) / _growBeats).clamp(
      0.0,
      1.0,
    );
    if (growProgress <= 0) return;
    final placement = geometry.placementForCue(cue, section);

    switch (runtime.grade) {
      case null when cue.isLong && runtime.isHolding:
        _drawHeld(canvas, geometry, scene, section, placement, cue);
      case null:
        _drawGrown(canvas, placement, cue, growProgress);
      case TimingGrade.miss:
        _drawGrown(canvas, placement, cue, cue.isLong ? 1 : growProgress);
      case TimingGrade.perfect:
        _drawFollicle(canvas, placement);
        _drawFalling(canvas, scene, placement, runtime, detachedFraction: 1);
      case TimingGrade.near:
        _drawBroken(canvas, placement.withLengthFraction(0.5), cue);
        _drawFalling(canvas, scene, placement, runtime, detachedFraction: 0.5);
    }
  }

  void _drawGrown(
    Canvas canvas,
    HairPlacement placement,
    HairCue cue,
    double progress,
  ) {
    if (cue.isLong) {
      _drawCurly(canvas, placement, cue, progress);
    } else {
      _drawShort(canvas, placement, cue, progress);
    }
  }

  void _drawShort(
    Canvas canvas,
    HairPlacement placement,
    HairCue cue,
    double progress,
  ) {
    const frames = HairAtlasRegions.shortHairFrames;
    final eased = Curves.easeOutCubic.transform(progress.clamp(0.0, 1.0));
    final source =
        frames[(eased * frames.length).floor().clamp(0, frames.length - 1)];
    final scale = placement.length / frames.last.height;
    drawOrientedSprite(
      canvas,
      _atlas,
      source,
      _paint,
      anchor: placement.anchor,
      direction: placement.direction,
      height: source.height * scale,
      flipX: cue.id.isOdd,
    );
  }

  void _drawCurly(
    Canvas canvas,
    HairPlacement placement,
    HairCue cue,
    double progress,
  ) {
    const frames = HairAtlasRegions.curlyLoopFrames;
    final eased = Curves.easeOutCubic.transform(progress.clamp(0.0, 1.0));
    final length = placement.length * CurlyHairShape.lengthFactor * eased;
    if (length <= 0) return;
    _drawCurlyParts(
      canvas,
      anchor: placement.anchor,
      direction: placement.direction,
      length: length,
      placement: placement,
      loopProgress: eased,
      loopFrame:
          frames[(eased * frames.length).floor().clamp(0, frames.length - 1)],
      flipX: cue.id.isOdd,
    );
  }

  /// A curly hair in the pincer's grip, stretched from its root to the jaws.
  void _drawHeld(
    Canvas canvas,
    StageGeometry geometry,
    StageSceneView scene,
    RhythmSection section,
    HairPlacement placement,
    HairCue cue,
  ) {
    const frames = HairAtlasRegions.curlyLoopFrames;
    final pincer = geometry.placementAt(
      section.visualProgressAtBeat(scene.pincerBeat),
    );
    final pullProgress = scene.longPullProgress;
    final tip =
        pincer.tip +
        pincer.direction * geometry.longHairPullDistance * pullProgress;
    final delta = tip - placement.anchor;
    if (delta.distanceSquared == 0) return;
    final eased = Curves.easeInOutCubic.transform(pullProgress);
    _drawCurlyParts(
      canvas,
      anchor: placement.anchor,
      direction: delta / delta.distance,
      length: delta.distance,
      placement: placement,
      loopProgress: 1 - eased,
      loopFrame:
          frames[((1 - eased) * (frames.length - 1)).round().clamp(
            0,
            frames.length - 1,
          )],
      flipX: cue.id.isOdd,
    );
  }

  void _drawCurlyParts(
    Canvas canvas, {
    required Offset anchor,
    required Offset direction,
    required double length,
    required HairPlacement placement,
    required double loopProgress,
    required Rect loopFrame,
    required bool flipX,
  }) {
    const stem = HairAtlasRegions.curlyStem;
    final shape = CurlyHairShape.of(
      hairLength: placement.length,
      length: length,
      loopProgress: loopProgress,
    );
    canvas.save();
    canvas.translate(anchor.dx, anchor.dy);
    canvas.rotate(spriteRotationFor(direction));
    if (flipX) canvas.scale(-1, 1);

    final stemWidth = shape.stemWidth;
    canvas.drawImageRect(
      _atlas,
      stem,
      Rect.fromLTWH(-stemWidth / 2, 0, stemWidth, length),
      _paint,
    );
    if (loopProgress > 0.03) {
      canvas.drawImageRect(
        _atlas,
        loopFrame,
        Rect.fromCenter(
          center: shape.loopCenter,
          width: shape.loopDiameter,
          height: shape.loopDiameter,
        ),
        _paint,
      );
    }
    canvas.restore();
  }

  void _drawBroken(Canvas canvas, HairPlacement placement, HairCue cue) {
    drawOrientedSprite(
      canvas,
      _atlas,
      HairAtlasRegions.brokenHair,
      _paint,
      anchor: placement.anchor,
      direction: placement.direction,
      height: placement.length,
      flipX: cue.id.isOdd,
    );
  }

  /// The plucked part tumbling away: the whole hair after a perfect hit, the
  /// outer half after a near one.
  void _drawFalling(
    Canvas canvas,
    StageSceneView scene,
    HairPlacement placement,
    CueRuntime runtime, {
    required double detachedFraction,
  }) {
    final cue = runtime.cue;
    final fall = cue.isLong ? _curlyFall : _shortFall;
    final t = fall.progress(scene.position, since: runtime.judgedAt);
    if (t == null) return;
    final pivot =
        placement.anchor +
        placement.direction * placement.length * (1 - detachedFraction);
    final detached = HairPlacement(
      anchor: pivot,
      direction: placement.direction,
      length: placement.length * detachedFraction,
    );
    final side = cue.id.isEven ? 1.0 : -1.0;
    canvas.save();
    canvas.translate(
      pivot.dx + side * fall.drift * t,
      pivot.dy + fall.drop * t + fall.gravity * t * t,
    );
    canvas.rotate(side * fall.spin * t);
    canvas.translate(-pivot.dx, -pivot.dy);
    if (detachedFraction < 1) {
      _drawBroken(canvas, detached, cue);
    } else {
      _drawGrown(canvas, detached, cue, 1);
    }
    canvas.restore();
  }

  void _drawFollicle(Canvas canvas, HairPlacement placement) {
    canvas.drawImageRect(
      _atlas,
      HairAtlasRegions.follicle,
      Rect.fromCenter(
        center: placement.anchor,
        width: _follicleDiameter,
        height: _follicleDiameter,
      ),
      _paint,
    );
  }
}

/// How a detached hair tumbles off the stage.
final class _Fall {
  const _Fall({
    required this.duration,
    required this.drift,
    required this.drop,
    required this.gravity,
    required this.spin,
  });

  final Duration duration;
  final double drift;
  final double drop;
  final double gravity;
  final double spin;

  /// 0–1 while the hair is in the air; null before it is judged and once it
  /// has left.
  double? progress(Duration position, {required Duration? since}) {
    if (since == null) return null;
    final elapsed = (position - since).inMicroseconds / duration.inMicroseconds;
    if (elapsed >= 1) return null;
    return elapsed.clamp(0.0, 1.0);
  }
}
