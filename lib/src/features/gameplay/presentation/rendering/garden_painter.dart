import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../stage/pluck_effect_event.dart';
import '../stage/stage_scene_view.dart';
import 'face_renderer.dart';
import 'garden_assets.dart';
import 'hair_renderer.dart';
import 'remember_cover_renderer.dart';
import 'stage_geometry.dart';
import 'tweezers_renderer.dart';

/// Composes the stage from its layers: bodies, hairs, face, remember cover,
/// and tweezers.
///
/// It repaints on [repaint] without rebuilding the widget tree, reads the
/// frame's state from [scene], and keeps its geometry until the canvas is
/// resized.
final class GardenPainter extends CustomPainter {
  GardenPainter({
    required this.scene,
    required this.assets,
    required this.pluckEffectFrame,
    required Listenable repaint,
  }) : super(repaint: Listenable.merge([repaint, pluckEffectFrame]));

  final StageSceneView scene;
  final GardenAssets assets;
  final ValueListenable<PluckEffectEvent?> pluckEffectFrame;
  final Paint _spritePaint = Paint()
    ..filterQuality = FilterQuality.medium
    ..isAntiAlias = true;
  late final FaceRenderer _face = FaceRenderer(assets.features, _spritePaint);
  late final HairRenderer _hair = HairRenderer(assets.hair, _spritePaint);
  late final TweezersRenderer _tweezers = TweezersRenderer(
    assets.hair,
    _spritePaint,
  );
  late final RememberCoverRenderer _rememberCover = RememberCoverRenderer(
    assets.remember,
    _spritePaint,
  );
  StageGeometry? _geometry;

  @override
  void paint(Canvas canvas, Size size) {
    var geometry = _geometry;
    if (geometry == null || geometry.size != size) {
      geometry = _geometry = StageGeometry(size);
    }
    final section = scene.visibleSection;
    final session = scene.session;
    final currentWorkspace = scene.workspaceSection;
    final nextWorkspace = scene.nextWorkspaceSection;
    final slide = Curves.easeInOutCubic.transform(scene.sectionSlideProgress);
    final currentOffset = Offset(-size.width * slide, -scene.onionLift);
    final incomingOffset = Offset(size.width * (1 - slide), 0);

    _drawBody(
      canvas,
      geometry,
      scene.vegetableSkinForSection(currentWorkspace?.index ?? 0),
      currentOffset,
    );
    if (nextWorkspace != null) {
      _drawBody(
        canvas,
        geometry,
        scene.vegetableSkinForSection(nextWorkspace.index),
        incomingOffset,
      );
    }

    canvas.save();
    canvas.translate(currentOffset.dx, currentOffset.dy);
    if (section != null && session != null) {
      for (final cue in section.hairs) {
        _hair.draw(canvas, geometry, scene, section, session.runtimeFor(cue));
      }
    }
    _face.draw(
      canvas,
      geometry,
      smile: scene.sectionSmileProgress > 0,
      reaction: scene.faceReactionProgress,
      pluckCount: scene.visibleSectionPluckCount,
    );
    canvas.restore();

    if (section != null) {
      canvas.save();
      canvas.translate(currentOffset.dx, 0);
      _rememberCover.draw(
        canvas,
        geometry,
        mode: scene.rememberCoverForSection(section.index),
        progress: scene.rememberCoverProgressFor(section),
      );
      canvas.restore();
    }

    if (slide > 0 && nextWorkspace != null) {
      canvas.save();
      canvas.translate(incomingOffset.dx, incomingOffset.dy);
      _face.draw(canvas, geometry, smile: false, reaction: 0, pluckCount: 0);
      canvas.restore();
    }

    if (section != null &&
        section.hairs.isNotEmpty &&
        scene.beat >= section.responseStartBeat - 1 &&
        scene.beat < section.endBeat) {
      canvas.save();
      canvas.translate(currentOffset.dx, 0);
      _tweezers.draw(
        canvas,
        geometry,
        scene,
        section,
        effect: pluckEffectFrame.value,
      );
      canvas.restore();
    }
  }

  void _drawBody(
    Canvas canvas,
    StageGeometry geometry,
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

  @override
  bool shouldRepaint(covariant GardenPainter oldDelegate) =>
      oldDelegate.assets != assets ||
      oldDelegate.scene != scene ||
      oldDelegate.pluckEffectFrame != pluckEffectFrame;
}
