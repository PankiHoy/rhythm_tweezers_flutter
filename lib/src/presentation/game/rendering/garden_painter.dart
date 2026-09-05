import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../../../domain/game/game_session.dart';
import '../../../domain/rhythm/remember_cover_sequence.dart';
import '../../../domain/rhythm/rhythm_chart.dart';
import '../game_controller.dart';
import 'garden_assets.dart';

part 'garden_geometry.dart';
part 'garden_sprite_regions.dart';

/// Allocation-free stage renderer. Gameplay state is read from the controller
/// and painted directly without rebuilding the widget tree each frame.
class GardenPainter extends CustomPainter {
  GardenPainter(this.controller, this.assets, this.pluckEffectFrame)
    : super(repaint: Listenable.merge([controller, pluckEffectFrame]));

  final GameController controller;
  final GardenAssets assets;
  final ValueListenable<PluckEffectEvent?> pluckEffectFrame;
  final Paint _spritePaint = Paint()
    ..filterQuality = FilterQuality.medium
    ..isAntiAlias = true;

  @override
  void paint(Canvas canvas, Size size) {
    final geometry = _StageGeometry(size);
    final section = controller.visibleSection;
    final session = controller.session;
    final currentWorkspace = controller.workspaceSection;
    final nextWorkspace = controller.nextWorkspaceSection;
    final slide = Curves.easeInOutCubic.transform(
      controller.sectionSlideProgress,
    );
    final currentOffset = Offset(-size.width * slide, -controller.onionLift);
    final incomingOffset = Offset(size.width * (1 - slide), 0);

    _drawCover(canvas, size, assets.background);
    _drawBody(
      canvas,
      geometry,
      controller.vegetableSkinForSection(currentWorkspace?.index ?? 0),
      currentOffset,
    );
    if (nextWorkspace != null) {
      _drawBody(
        canvas,
        geometry,
        controller.vegetableSkinForSection(nextWorkspace.index),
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
      smile: controller.sectionSmileProgress > 0,
      reaction: controller.faceReactionProgress,
      pluckCount: controller.visibleSectionPluckCount,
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
        controller.beat >= section.responseStartBeat - 1 &&
        controller.beat < section.endBeat) {
      canvas.save();
      canvas.translate(currentOffset.dx, 0);
      _drawTweezers(canvas, geometry, section);
      canvas.restore();
    }
  }

  void _drawCover(Canvas canvas, Size size, ui.Image image) {
    final imageSize = Size(image.width.toDouble(), image.height.toDouble());
    final fitted = applyBoxFit(BoxFit.cover, imageSize, size);
    final source = Alignment.center.inscribe(
      fitted.source,
      Offset.zero & imageSize,
    );
    final destination = Alignment.center.inscribe(
      fitted.destination,
      Offset.zero & size,
    );
    canvas.drawImageRect(image, source, destination, _spritePaint);
  }

  void _drawRememberCover(
    Canvas canvas,
    _StageGeometry geometry,
    RhythmSection section,
  ) {
    final mode = controller.rememberCoverForSection(section.index);
    final progress = controller.rememberCoverProgressFor(section);
    if (mode == RememberCoverMode.none || progress <= 0) return;

    final eased = Curves.easeOutCubic.transform(progress);
    if (mode == RememberCoverMode.full) {
      _drawFullRememberCover(canvas, geometry, eased);
      return;
    }
    _drawPartialRememberCover(
      canvas,
      geometry,
      eased,
      left: mode == RememberCoverMode.left,
    );
  }

  void _drawFullRememberCover(
    Canvas canvas,
    _StageGeometry geometry,
    double progress,
  ) {
    final pairWidth = _rememberPair.width * geometry.bodyScale;
    final pairHeight = _rememberPair.height * geometry.bodyScale;
    final pairTop =
        geometry.bodySourcePoint(const Offset(456, 385)).dy +
        _rememberVerticalOffset;
    final pairBottom = pairTop + pairHeight;
    final pairRect = Rect.fromLTWH(
      (geometry.size.width - pairWidth) / 2,
      pairTop,
      pairWidth,
      pairHeight,
    );
    final handHeight = _rememberHand.height * geometry.bodyScale;
    final handWidth = _rememberHand.width * geometry.bodyScale;
    final handRect = Rect.fromLTWH(
      geometry.size.width / 2 - _rememberHandStemCenterX * geometry.bodyScale,
      pairBottom - 4,
      handWidth,
      handHeight,
    );
    final hiddenOffset = Offset(
      0,
      (1 - progress) * (geometry.size.height - pairRect.top + 24),
    );

    canvas.drawImageRect(
      assets.remember,
      _rememberHand,
      handRect.shift(hiddenOffset),
      _spritePaint,
    );
    canvas.drawImageRect(
      assets.remember,
      _rememberPair,
      pairRect.shift(hiddenOffset),
      _spritePaint,
    );
  }

  void _drawPartialRememberCover(
    Canvas canvas,
    _StageGeometry geometry,
    double progress, {
    required bool left,
  }) {
    // The first atlas sprite is the leaf shown on the screen's right side;
    // the third one is its authored left-side counterpart.
    final source = left ? _rememberRight : _rememberLeft;
    final height = source.height * geometry.bodyScale;
    final width = source.width * geometry.bodyScale;
    final rightTargetLeft = geometry.bodySourcePoint(const Offset(430, 0)).dx;
    final targetLeft = left
        ? geometry.size.width - rightTargetLeft - width
        : rightTargetLeft;
    final targetTop =
        geometry.bodySourcePoint(const Offset(456, 471)).dy +
        _rememberVerticalOffset;
    final target = Rect.fromLTWH(targetLeft, targetTop, width, height);
    final remaining = 1 - progress;
    final hiddenOffset = Offset(
      (left ? -1 : 1) * geometry.size.width * 0.12 * remaining * remaining,
      geometry.size.height * 0.85 * remaining,
    );
    canvas.drawImageRect(
      assets.remember,
      source,
      target.shift(hiddenOffset),
      _spritePaint,
    );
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
    final growProgress = ((controller.beat - cue.growBeat) / 0.34).clamp(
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
        _drawShortHair(canvas, _withLengthFraction(placement, 0.5), 1, cue);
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
            section.visualProgressAtBeat(controller.pincerBeat),
          );
          final pullProgress = controller.longPullProgress;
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
        _drawShortHair(canvas, _withLengthFraction(placement, 0.5), 1, cue);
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
    _drawCurlyHair(canvas, detached, 1, cue);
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
    _drawShortHair(canvas, detached, 1, cue);
    canvas.restore();
  }

  double? _fallProgress(CueRuntime runtime, Duration duration) {
    final judgedAt = runtime.judgedAt;
    if (judgedAt == null) return null;
    final elapsed =
        (controller.position - judgedAt).inMicroseconds /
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

  void _drawTweezers(
    Canvas canvas,
    _StageGeometry geometry,
    RhythmSection section,
  ) {
    final progress = section.visualProgressAtBeat(controller.pincerBeat);
    final placement = geometry.placementAt(progress);
    final target =
        placement.tip +
        placement.direction *
            geometry.longHairPullDistance *
            controller.longPullProgress;
    final closed = controller.pincerClosed;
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
      oldDelegate.controller != controller ||
      oldDelegate.pluckEffectFrame != pluckEffectFrame;
}
