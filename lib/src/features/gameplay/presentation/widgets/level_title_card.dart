import 'package:flutter/material.dart';

import '../../../../core/branding/app_brand.dart';
import '../../../../core/ui/theme/rhythm_theme.dart';
import '../../../../core/ui/widgets/outlined_text.dart';
import '../../../../core/ui/widgets/scenery.dart';
import '../../../../core/ui/widgets/screen_frame.dart';
import '../../../levels/domain/game_mode.dart';
import '../../../levels/presentation/mode_badges.dart';
import '../rendering/vegetable_portrait_painter.dart';
import 'vegetable_portrait.dart';

/// Level title card shown while the chart and music are prepared.
final class LevelTitleCard extends StatelessWidget {
  const LevelTitleCard({
    super.key,
    required this.title,
    required this.levelNumber,
    required this.loading,
    this.mode = GameMode.normal,
  });

  /// Falls back to the product name for a level outside the catalog.
  final String? title;
  final int? levelNumber;

  /// Shows the spinner; it leaves the tree with the loading phase.
  final bool loading;

  /// Hard runs carry a mode sticker under the title.
  final GameMode mode;

  @override
  Widget build(BuildContext context) {
    final palette = RhythmPalette.of(context);
    final brand = AppBrand.of(context);
    return Stack(
      fit: StackFit.expand,
      children: [
        const SkyBackdrop(),
        ScreenFrame(
          child: Stack(
            children: [
              Align(
                alignment: Alignment.topLeft,
                // Tilted about its top-right corner, the rest dips below it,
                // so the whole title stays inside the frame.
                child: Transform.rotate(
                  angle: -0.04,
                  alignment: Alignment.topRight,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      OutlinedText(
                        title ?? brand.displayName,
                        style: RhythmType.display(68),
                        fill: palette.titleFill,
                        stroke: palette.titleStroke,
                        strokeWidth: 10,
                        halo: palette.titleHalo,
                        haloWidth: 5,
                      ),
                      if (mode != GameMode.normal) ...[
                        const SizedBox(height: 12),
                        ModeTag(mode: mode),
                      ],
                    ],
                  ),
                ),
              ),
              Align(
                alignment: const Alignment(0.8, 1),
                child: VegetablePortrait(
                  size: const Size.square(230),
                  vegetable: (levelNumber ?? 1) - 1,
                  expression: PortraitExpression.happy,
                ),
              ),
              if (loading)
                Align(
                  alignment: Alignment.bottomLeft,
                  child: SizedBox.square(
                    dimension: 26,
                    child: CircularProgressIndicator(
                      strokeWidth: 3,
                      color: palette.ink,
                    ),
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}
