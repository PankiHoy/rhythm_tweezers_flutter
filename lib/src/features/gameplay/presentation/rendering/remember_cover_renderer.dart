import 'dart:ui';

import 'package:flutter/animation.dart';

import '../../domain/remember_cover_sequence.dart';
import 'garden_sprite_regions.dart';
import 'stage_geometry.dart';

/// Where the Remember sprites rest once they have slid in, as in the
/// reference game, in body source pixels.
final class RememberCoverLayout {
  RememberCoverLayout(StageGeometry geometry)
    : _scale = geometry.coverScale,
      _centerX = geometry.bodyRect.center.dx,
      _pairTopY = geometry.bodySourcePoint(const Offset(0, _pairTop)).dy,
      _leafTopY = geometry.bodySourcePoint(const Offset(0, _leafTop)).dy,
      _innerEdgeX = geometry
          .bodySourcePoint(const Offset(_leafInnerEdge, 0))
          .dx;

  /// Top of the held pair, and of a single leaf.
  static const _pairTop = 212.3;
  static const _leafTop = 276.5;

  /// Left edge of the single leaf on the screen's right half; the left-half
  /// leaf mirrors it.
  static const _leafInnerEdge = 430.0;

  /// The hand's top tucks under the pair, in atlas pixels below its top.
  static const _handBelowPairTop = 541.0;

  final double _scale;
  final double _centerX;
  final double _pairTopY;
  final double _leafTopY;
  final double _innerEdgeX;

  /// The held pair, centred over the beard.
  late final Rect pair = Rect.fromLTWH(
    _centerX - RememberAtlasRegions.pair.width * _scale / 2,
    _pairTopY,
    RememberAtlasRegions.pair.width * _scale,
    RememberAtlasRegions.pair.height * _scale,
  );

  /// The hand holding the pair, its stem under the pair's middle.
  late final Rect hand = Rect.fromLTWH(
    _centerX - RememberAtlasRegions.handStemCenterX * _scale,
    pair.top + _handBelowPairTop * _scale,
    RememberAtlasRegions.hand.width * _scale,
    RememberAtlasRegions.hand.height * _scale,
  );

  /// A single leaf with its hand over one half of the beard.
  Rect leaf({required bool left}) {
    final source = left
        ? RememberAtlasRegions.right
        : RememberAtlasRegions.left;
    final width = source.width * _scale;
    return Rect.fromLTWH(
      left ? 2 * _centerX - _innerEdgeX - width : _innerEdgeX,
      _leafTopY,
      width,
      source.height * _scale,
    );
  }
}

/// Slides the "remember" leaves over the beard: one leaf for a covered half,
/// a held pair for the whole section, resting where [RememberCoverLayout]
/// puts them.
final class RememberCoverRenderer {
  const RememberCoverRenderer(this._atlas, this._paint);

  final Image _atlas;
  final Paint _paint;

  /// [progress] runs 0–1 over the cover's entrance.
  void draw(
    Canvas canvas,
    StageGeometry geometry, {
    required RememberCoverMode mode,
    required double progress,
  }) {
    if (mode == RememberCoverMode.none || progress <= 0) return;

    final eased = Curves.easeOutCubic.transform(progress);
    final layout = RememberCoverLayout(geometry);
    if (mode == RememberCoverMode.full) {
      _drawFull(canvas, geometry, layout, eased);
    } else {
      _drawPartial(
        canvas,
        geometry,
        layout,
        eased,
        left: mode == RememberCoverMode.left,
      );
    }
  }

  void _drawFull(
    Canvas canvas,
    StageGeometry geometry,
    RememberCoverLayout layout,
    double progress,
  ) {
    final hiddenOffset = Offset(
      0,
      (1 - progress) * (geometry.size.height - layout.pair.top + 24),
    );
    // The fingers close over the stem, so the hand goes on top.
    canvas.drawImageRect(
      _atlas,
      RememberAtlasRegions.pair,
      layout.pair.shift(hiddenOffset),
      _paint,
    );
    canvas.drawImageRect(
      _atlas,
      RememberAtlasRegions.hand,
      layout.hand.shift(hiddenOffset),
      _paint,
    );
  }

  void _drawPartial(
    Canvas canvas,
    StageGeometry geometry,
    RememberCoverLayout layout,
    double progress, {
    required bool left,
  }) {
    // The first atlas sprite is the leaf shown on the screen's right side;
    // the third one is its authored left-side counterpart.
    final source = left
        ? RememberAtlasRegions.right
        : RememberAtlasRegions.left;
    final remaining = 1 - progress;
    final hiddenOffset = Offset(
      (left ? -1 : 1) * geometry.size.width * 0.12 * remaining * remaining,
      geometry.size.height * 0.85 * remaining,
    );
    canvas.drawImageRect(
      _atlas,
      source,
      layout.leaf(left: left).shift(hiddenOffset),
      _paint,
    );
  }
}
