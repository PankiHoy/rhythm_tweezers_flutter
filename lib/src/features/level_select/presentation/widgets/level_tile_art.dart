import 'package:flutter/material.dart';

import '../../../../core/ui/theme/rhythm_theme.dart';
import '../../../../core/ui/widgets/outlined_text.dart';
import '../../../gameplay/presentation/rendering/garden_assets.dart';
import '../../../gameplay/presentation/rendering/stage_background_painter.dart';
import '../../../gameplay/presentation/widgets/stage_art_scope.dart';
import '../../../gameplay/presentation/widgets/vegetable_portrait.dart';

/// How much of a level's sticker is revealed.
enum LevelTileMode { open, locked, comingSoon }

/// The level's "game icon": the stage background with its vegetable, framed
/// like a sticker. Locked levels and coming-soon slots dim the scene and show
/// the vegetable as a mystery silhouette, under a padlock or a question mark.
final class LevelTileArt extends StatelessWidget {
  const LevelTileArt({
    super.key,
    required this.number,
    required this.mode,
    required this.depth,
  });

  /// How far an unpressed tile stands off the page.
  static const restingDepth = 6.0;

  final int number;
  final LevelTileMode mode;

  /// Height of the drop shadow; shrinks while the tile is pressed.
  final double depth;

  static const _dim = ColorFilter.mode(Color(0x99302838), BlendMode.srcATop);
  static const _silhouette = ColorFilter.mode(
    Color(0xFF2A2233),
    BlendMode.srcIn,
  );

  @override
  Widget build(BuildContext context) {
    final palette = RhythmPalette.of(context);
    final art = StageArtScope.maybeOf(context);
    final hidden = mode != LevelTileMode.open;
    const radius = BorderRadius.all(Radius.circular(24));
    final tint = ColoredBox(color: palette.levelTint(number));
    final background = art == null
        ? tint
        : ValueListenableBuilder<StageArt?>(
            valueListenable: art,
            builder: (context, loaded, _) => loaded == null
                ? tint
                : CustomPaint(
                    painter: StageBackgroundPainter(loaded.background),
                  ),
          );
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: radius,
        boxShadow: [BoxShadow(color: palette.ink, offset: Offset(0, depth))],
      ),
      child: ClipRRect(
        borderRadius: radius,
        child: LayoutBuilder(
          builder: (context, constraints) {
            final side = constraints.maxWidth;
            Widget portrait = VegetablePortrait(
              size: Size.square(side * 0.92),
              vegetable: number - 1,
            );
            if (hidden) {
              portrait = ColorFiltered(
                colorFilter: _silhouette,
                child: portrait,
              );
            }
            return Stack(
              fit: StackFit.expand,
              children: [
                if (hidden)
                  ColorFiltered(colorFilter: _dim, child: background)
                else
                  background,
                Align(alignment: Alignment.bottomCenter, child: portrait),
                if (mode == LevelTileMode.locked)
                  Center(
                    child: Icon(
                      Icons.lock_rounded,
                      size: 64,
                      color: palette.surface,
                      shadows: [Shadow(color: palette.ink, blurRadius: 2)],
                    ),
                  ),
                if (mode == LevelTileMode.comingSoon)
                  Center(
                    child: OutlinedText(
                      '?',
                      style: RhythmType.display(side * 0.45),
                      fill: palette.surface,
                      stroke: palette.ink,
                      strokeWidth: side * 0.045,
                    ),
                  ),
                DecoratedBox(
                  decoration: BoxDecoration(
                    borderRadius: radius,
                    border: Border.all(color: palette.ink, width: 5),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}
