import 'dart:ui';

import 'package:flutter/animation.dart';

import '../../domain/remember_cover_sequence.dart';
import 'garden_sprite_regions.dart';
import 'stage_geometry.dart';

/// Slides the "remember" leaves over the beard: one leaf for a covered half,
/// a held pair for the whole section.
final class RememberCoverRenderer {
  const RememberCoverRenderer(this._atlas, this._paint);

  /// Lifts the leaves from their authored position onto the beard.
  static const _verticalOffset = -50.0;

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
    if (mode == RememberCoverMode.full) {
      _drawFull(canvas, geometry, eased);
    } else {
      _drawPartial(
        canvas,
        geometry,
        eased,
        left: mode == RememberCoverMode.left,
      );
    }
  }

  void _drawFull(Canvas canvas, StageGeometry geometry, double progress) {
    const pair = RememberAtlasRegions.pair;
    const hand = RememberAtlasRegions.hand;
    final scale = geometry.bodyScale;
    final pairRect = Rect.fromLTWH(
      (geometry.size.width - pair.width * scale) / 2,
      geometry.bodySourcePoint(const Offset(456, 385)).dy + _verticalOffset,
      pair.width * scale,
      pair.height * scale,
    );
    final handRect = Rect.fromLTWH(
      geometry.size.width / 2 - RememberAtlasRegions.handStemCenterX * scale,
      pairRect.bottom - 4,
      hand.width * scale,
      hand.height * scale,
    );
    final hiddenOffset = Offset(
      0,
      (1 - progress) * (geometry.size.height - pairRect.top + 24),
    );

    canvas.drawImageRect(_atlas, hand, handRect.shift(hiddenOffset), _paint);
    canvas.drawImageRect(_atlas, pair, pairRect.shift(hiddenOffset), _paint);
  }

  void _drawPartial(
    Canvas canvas,
    StageGeometry geometry,
    double progress, {
    required bool left,
  }) {
    // The first atlas sprite is the leaf shown on the screen's right side;
    // the third one is its authored left-side counterpart.
    final source = left
        ? RememberAtlasRegions.right
        : RememberAtlasRegions.left;
    final height = source.height * geometry.bodyScale;
    final width = source.width * geometry.bodyScale;
    final rightTargetLeft = geometry.bodySourcePoint(const Offset(430, 0)).dx;
    final target = Rect.fromLTWH(
      left ? geometry.size.width - rightTargetLeft - width : rightTargetLeft,
      geometry.bodySourcePoint(const Offset(456, 471)).dy + _verticalOffset,
      width,
      height,
    );
    final remaining = 1 - progress;
    final hiddenOffset = Offset(
      (left ? -1 : 1) * geometry.size.width * 0.12 * remaining * remaining,
      geometry.size.height * 0.85 * remaining,
    );
    canvas.drawImageRect(_atlas, source, target.shift(hiddenOffset), _paint);
  }
}
