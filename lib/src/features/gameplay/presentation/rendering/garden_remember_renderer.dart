part of 'garden_painter.dart';

extension _GardenRememberRenderer on GardenPainter {
  void _drawRememberCover(
    Canvas canvas,
    _StageGeometry geometry,
    RhythmSection section,
  ) {
    final mode = viewModel.rememberCoverForSection(section.index);
    final progress = viewModel.rememberCoverProgressFor(section);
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
}
