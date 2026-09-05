import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../../../levels/domain/rhythm_chart.dart';
import '../../domain/game_session.dart';
import '../../domain/remember_cover_sequence.dart';
import '../gameplay_state.dart';
import '../gameplay_view_model.dart';
import 'garden_assets.dart';

part 'garden_geometry.dart';
part 'garden_face_renderer.dart';
part 'garden_remember_renderer.dart';
part 'garden_sprite_regions.dart';

/// Allocation-free stage renderer. Gameplay state is read from the viewModel
/// and painted directly without rebuilding the widget tree each frame.
final class GardenPainter extends CustomPainter {
  GardenPainter(this.viewModel, this.assets, this.pluckEffectFrame)
    : super(
        repaint: Listenable.merge([viewModel.frameRepaint, pluckEffectFrame]),
      );

  final GameplayViewModel viewModel;
  final GardenAssets assets;
  final ValueListenable<PluckEffectEvent?> pluckEffectFrame;
  final Paint _spritePaint = Paint()
    ..filterQuality = FilterQuality.medium
    ..isAntiAlias = true;

  @override
  void paint(Canvas canvas, Size size) {
    final geometry = _StageGeometry(size);
    final section = viewModel.visibleSection;
    final session = viewModel.session;
    final currentWorkspace = viewModel.workspaceSection;
    final nextWorkspace = viewModel.nextWorkspaceSection;
    final slide = Curves.easeInOutCubic.transform(
      viewModel.sectionSlideProgress,
    );
    final currentOffset = Offset(-size.width * slide, -viewModel.onionLift);
    final incomingOffset = Offset(size.width * (1 - slide), 0);

    _drawBody(
      canvas,
      geometry,
      viewModel.vegetableSkinForSection(currentWorkspace?.index ?? 0),
      currentOffset,
    );
    if (nextWorkspace != null) {
      _drawBody(
        canvas,
        geometry,
        viewModel.vegetableSkinForSection(nextWorkspace.index),
        incomingOffset,
      );
    }

    canvas.save();
    canvas.translate(currentOffset.dx, currentOffset.dy);
    if (section != null && session != null) {
      for (final cue in section.hairs) {
        _drawHair(canvas, geometry, section, session.runtimeFor(cue));
      }
    }
    _drawFace(
      canvas,
      geometry,
      smile: viewModel.sectionSmileProgress > 0,
      reaction: viewModel.faceReactionProgress,
      pluckCount: viewModel.visibleSectionPluckCount,
    );
    canvas.restore();

    if (section != null) {
      canvas.save();
      canvas.translate(currentOffset.dx, 0);
      _drawRememberCover(canvas, geometry, section);
      canvas.restore();
    }

    if (slide > 0 && nextWorkspace != null) {
      canvas.save();
      canvas.translate(incomingOffset.dx, incomingOffset.dy);
      _drawFace(canvas, geometry, smile: false, reaction: 0, pluckCount: 0);
      canvas.restore();
    }

    if (section != null &&
        section.hairs.isNotEmpty &&
        viewModel.beat >= section.responseStartBeat - 1 &&
        viewModel.beat < section.endBeat) {
      canvas.save();
      canvas.translate(currentOffset.dx, 0);
      _drawTweezers(canvas, geometry, section);
      canvas.restore();
    }
  }

  void _drawBody(
    Canvas canvas,
    _StageGeometry geometry,
    int skinIndex,
    Offset offset,
  ) {
    final image = assets.bodies[skinIndex.clamp(0, assets.bodies.length - 1)];
    final source = Rect.fromLTWH(
      0,
      0,
      image.width.toDouble(),
      image.height.toDouble(),
    );
    canvas.drawImageRect(
      image,
      source,
      geometry.bodyRect.shift(offset),
      _spritePaint,
    );
  }

  void _drawHair(
    Canvas canvas,
    _StageGeometry geometry,
    RhythmSection section,
    CueRuntime runtime,
  ) {
    final cue = runtime.cue;
    final growProgress = ((viewModel.beat - cue.growBeat) / 0.34).clamp(
      0.0,
      1.0,
    );
    if (growProgress <= 0) return;
    final placement = geometry.placementForCue(cue, section);

    if (cue.isLong) {
      _drawLongHair(
        canvas,
        geometry,
        section,
        placement,
        runtime,
        growProgress,
      );
      return;
    }

    switch (runtime.grade) {
      case null:
      case TimingGrade.miss:
        _drawShortHair(canvas, placement, growProgress, cue);
      case TimingGrade.perfect:
        _drawFollicle(canvas, placement);
        _drawFallingHair(canvas, placement, runtime, cue, detachedFraction: 1);
      case TimingGrade.near:
        _drawBrokenHair(canvas, _withLengthFraction(placement, 0.5), cue);
        _drawFallingHair(
          canvas,
          placement,
          runtime,
          cue,
          detachedFraction: 0.5,
        );
    }
  }

  void _drawLongHair(
    Canvas canvas,
    _StageGeometry geometry,
    RhythmSection section,
    _HairPlacement placement,
    CueRuntime runtime,
    double growProgress,
  ) {
    final cue = runtime.cue;
    switch (runtime.grade) {
      case null:
        if (runtime.isHolding) {
          final pincer = geometry.placementAt(
            section.visualProgressAtBeat(viewModel.pincerBeat),
          );
          final pullProgress = viewModel.longPullProgress;
          final pulledTip =
              pincer.tip +
              pincer.direction * geometry.longHairPullDistance * pullProgress;
          _drawHeldLongHair(
            canvas,
            placement.anchor,
            pulledTip,
            pullProgress,
            cue,
          );
        } else {
          _drawCurlyHair(canvas, placement, growProgress, cue);
        }
      case TimingGrade.miss:
        _drawCurlyHair(canvas, placement, 1, cue);
      case TimingGrade.perfect:
        _drawFollicle(canvas, placement);
        _drawFallingCurlyHair(
          canvas,
          placement,
          runtime,
          cue,
          detachedFraction: 1,
        );
      case TimingGrade.near:
        _drawBrokenHair(canvas, _withLengthFraction(placement, 0.5), cue);
        _drawFallingCurlyHair(
          canvas,
          placement,
          runtime,
          cue,
          detachedFraction: 0.5,
        );
    }
  }

  void _drawShortHair(
    Canvas canvas,
    _HairPlacement placement,
    double progress,
    HairCue cue,
  ) {
    final eased = Curves.easeOutCubic.transform(progress.clamp(0.0, 1.0));
    final index = (eased * _shortHairFrames.length).floor().clamp(
      0,
      _shortHairFrames.length - 1,
    );
    final source = _shortHairFrames[index];
    final scale = placement.length / _shortHairFrames.last.height;
    _drawOrientedSprite(
      canvas,
      assets.hair,
      source,
      placement.anchor,
      placement.direction,
      height: source.height * scale,
      flipX: cue.id.isOdd,
    );
  }

  void _drawCurlyHair(
    Canvas canvas,
    _HairPlacement placement,
    double progress,
    HairCue cue,
  ) {
    final eased = Curves.easeOutCubic.transform(progress.clamp(0.0, 1.0));
    final length = placement.length * 1.22 * eased;
    if (length <= 0) return;
    final loopIndex = (eased * _curlyLoopFrames.length).floor().clamp(
      0,
      _curlyLoopFrames.length - 1,
    );
    _drawCurlyParts(
      canvas,
      anchor: placement.anchor,
      direction: placement.direction,
      length: length,
      loopProgress: eased,
      loopFrame: _curlyLoopFrames[loopIndex],
      flipX: cue.id.isOdd,
    );
  }

  void _drawBrokenHair(Canvas canvas, _HairPlacement placement, HairCue cue) {
    _drawOrientedSprite(
      canvas,
      assets.hair,
      _brokenHair,
      placement.anchor,
      placement.direction,
      height: placement.length,
      flipX: cue.id.isOdd,
    );
  }

  void _drawHeldLongHair(
    Canvas canvas,
    Offset anchor,
    Offset tip,
    double progress,
    HairCue cue,
  ) {
    final delta = tip - anchor;
    if (delta.distanceSquared == 0) return;
    final eased = Curves.easeInOutCubic.transform(progress);
    final loopIndex = ((1 - eased) * (_curlyLoopFrames.length - 1))
        .round()
        .clamp(0, _curlyLoopFrames.length - 1);
    _drawCurlyParts(
      canvas,
      anchor: anchor,
      direction: delta / delta.distance,
      length: delta.distance,
      loopProgress: 1 - eased,
      loopFrame: _curlyLoopFrames[loopIndex],
      flipX: cue.id.isOdd,
    );
  }

  void _drawCurlyParts(
    Canvas canvas, {
    required Offset anchor,
    required Offset direction,
    required double length,
    required double loopProgress,
    required Rect loopFrame,
    required bool flipX,
  }) {
    canvas.save();
    canvas.translate(anchor.dx, anchor.dy);
    canvas.rotate(math.atan2(direction.dy, direction.dx) - math.pi / 2);
    if (flipX) canvas.scale(-1, 1);

    final stemWidth = math.min(
      _curlyStem.width / _curlyStem.height * length * 1.55,
      10.0,
    );
    canvas.drawImageRect(
      assets.hair,
      _curlyStem,
      Rect.fromLTWH(-stemWidth / 2, 0, stemWidth, length),
      _spritePaint,
    );
    if (loopProgress > 0.03) {
      final diameter = math.min(length * 0.46, 35.0) * loopProgress;
      final center = Offset(diameter * 0.38, length * 0.34);
      canvas.drawImageRect(
        assets.hair,
        loopFrame,
        Rect.fromCenter(center: center, width: diameter, height: diameter),
        _spritePaint,
      );
    }
    canvas.restore();
  }

  void _drawFallingCurlyHair(
    Canvas canvas,
    _HairPlacement placement,
    CueRuntime runtime,
    HairCue cue, {
    required double detachedFraction,
  }) {
    final t = _fallProgress(runtime, const Duration(milliseconds: 620));
    if (t == null) return;
    final remainingFraction = 1 - detachedFraction;
    final pivot =
        placement.anchor +
        placement.direction * placement.length * remainingFraction;
    final detached = _HairPlacement(
      anchor: pivot,
      direction: placement.direction,
      length: placement.length * detachedFraction,
    );
    final side = cue.id.isEven ? 1.0 : -1.0;
    canvas.save();
    canvas.translate(pivot.dx + side * 42 * t, pivot.dy + 18 * t + 190 * t * t);
    canvas.rotate(side * 1.35 * t);
    canvas.translate(-pivot.dx, -pivot.dy);
    if (detachedFraction < 1) {
      _drawBrokenHair(canvas, detached, cue);
    } else {
      _drawCurlyHair(canvas, detached, 1, cue);
    }
    canvas.restore();
  }

  _HairPlacement _withLengthFraction(
    _HairPlacement placement,
    double fraction,
  ) => _HairPlacement(
    anchor: placement.anchor,
    direction: placement.direction,
    length: placement.length * fraction,
  );

  void _drawFallingHair(
    Canvas canvas,
    _HairPlacement placement,
    CueRuntime runtime,
    HairCue cue, {
    required double detachedFraction,
  }) {
    final t = _fallProgress(runtime, const Duration(milliseconds: 540));
    if (t == null) return;
    final remainingFraction = 1 - detachedFraction;
    final pivot =
        placement.anchor +
        placement.direction * placement.length * remainingFraction;
    final detached = _HairPlacement(
      anchor: pivot,
      direction: placement.direction,
      length: placement.length * detachedFraction,
    );
    final side = cue.id.isEven ? 1.0 : -1.0;
    canvas.save();
    canvas.translate(pivot.dx + side * 34 * t, pivot.dy + 16 * t + 170 * t * t);
    canvas.rotate(side * 1.1 * t);
    canvas.translate(-pivot.dx, -pivot.dy);
    if (detachedFraction < 1) {
      _drawBrokenHair(canvas, detached, cue);
    } else {
      _drawShortHair(canvas, detached, 1, cue);
    }
    canvas.restore();
  }

  double? _fallProgress(CueRuntime runtime, Duration duration) {
    final judgedAt = runtime.judgedAt;
    if (judgedAt == null) return null;
    final elapsed =
        (viewModel.position - judgedAt).inMicroseconds /
        duration.inMicroseconds;
    if (elapsed >= 1) return null;
    return elapsed.clamp(0.0, 1.0);
  }

  void _drawFollicle(Canvas canvas, _HairPlacement placement) {
    const diameter = 4.4;
    canvas.drawImageRect(
      assets.hair,
      _follicle,
      Rect.fromCenter(
        center: placement.anchor,
        width: diameter,
        height: diameter,
      ),
      _spritePaint,
    );
  }

  void _drawTweezers(
    Canvas canvas,
    _StageGeometry geometry,
    RhythmSection section,
  ) {
    final progress = section.visualProgressAtBeat(viewModel.pincerBeat);
    final placement = geometry.placementAt(progress);
    final target =
        placement.tip +
        placement.direction *
            geometry.longHairPullDistance *
            viewModel.longPullProgress;
    final closed = viewModel.pincerClosed;
    final source = closed ? _closedPincer : _openPincer;
    final height = math.min(105.0, geometry.size.height * 0.24);
    final effect = pluckEffectFrame.value;
    if (effect != null && effect.cue.sectionIndex == section.index) {
      final jawPlacement = geometry.placementAt(
        section.visualProgressAtBeat(effect.jawBeat),
      );
      final rootPlacement = geometry.placementForCue(effect.cue, section);
      _drawPluckEffect(
        canvas,
        jaw:
            jawPlacement.tip +
            jawPlacement.direction *
                geometry.longHairPullDistance *
                effect.pullProgress,
        root: rootPlacement.anchor,
        direction: jawPlacement.direction,
        pincerHeight: height,
      );
    }
    _drawOrientedSprite(
      canvas,
      assets.hair,
      source,
      target,
      placement.direction,
      height: height,
    );
  }

  void _drawPluckEffect(
    Canvas canvas, {
    required Offset jaw,
    required Offset root,
    required Offset direction,
    required double pincerHeight,
  }) {
    final spriteScale = pincerHeight / _closedPincer.height;
    final handleEnd = jaw + direction * pincerHeight;

    // Authored motion lines sit behind the pincer handle.
    _drawEffectFromOrigin(
      canvas,
      source: _pluckLines,
      origin: handleEnd + direction * (4 * spriteScale),
      direction: direction,
      scale: spriteScale,
      extendsForward: true,
    );

    // One burst belongs to the jaws, where the detached hair is gripped.
    _drawEffectFromOrigin(
      canvas,
      source: _pluckBurst,
      origin: jaw - direction * (2 * spriteScale),
      direction: direction,
      scale: spriteScale,
    );

    // The second burst and dot are anchored to the follicle on the head.
    _drawEffectFromOrigin(
      canvas,
      source: _pluckRays,
      origin: root,
      direction: direction,
      scale: spriteScale,
    );
    final dotSize = 10 * spriteScale;
    canvas.drawImageRect(
      assets.hair,
      _follicle,
      Rect.fromCenter(center: root, width: dotSize, height: dotSize),
      _spritePaint,
    );
  }

  void _drawEffectFromOrigin(
    Canvas canvas, {
    required Rect source,
    required Offset origin,
    required Offset direction,
    required double scale,
    bool extendsForward = false,
  }) {
    final width = source.width * scale;
    final height = source.height * scale;
    canvas.save();
    canvas.translate(origin.dx, origin.dy);
    canvas.rotate(math.atan2(direction.dy, direction.dx) - math.pi / 2);
    canvas.drawImageRect(
      assets.hair,
      source,
      Rect.fromLTWH(-width / 2, extendsForward ? 0 : -height, width, height),
      _spritePaint,
    );
    canvas.restore();
  }

  void _drawOrientedSprite(
    Canvas canvas,
    ui.Image atlas,
    Rect source,
    Offset anchor,
    Offset direction, {
    required double height,
    bool flipX = false,
  }) {
    final width = source.width / source.height * height;
    canvas.save();
    canvas.translate(anchor.dx, anchor.dy);
    canvas.rotate(math.atan2(direction.dy, direction.dx) - math.pi / 2);
    if (flipX) canvas.scale(-1, 1);
    canvas.drawImageRect(
      atlas,
      source,
      Rect.fromLTWH(-width / 2, 0, width, height),
      _spritePaint,
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant GardenPainter oldDelegate) =>
      oldDelegate.assets != assets ||
      oldDelegate.viewModel != viewModel ||
      oldDelegate.pluckEffectFrame != pluckEffectFrame;
}
