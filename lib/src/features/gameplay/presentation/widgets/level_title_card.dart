import 'package:flutter/material.dart';

import '../../../../core/branding/app_brand.dart';
import '../../../../core/ui/theme/rhythm_theme.dart';
import '../../../../core/ui/widgets/outlined_text.dart';
import '../../../../core/ui/widgets/scenery.dart';
import '../../../levels/domain/game_mode.dart';
import '../../../levels/presentation/mode_presentation.dart';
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
        SafeArea(
          minimum: const EdgeInsets.fromLTRB(40, 28, 40, 28),
          child: Stack(
            children: [
              Align(
                alignment: Alignment.topLeft,
                child: Transform.rotate(
                  angle: -0.04,
                  alignment: Alignment.topLeft,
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
                        _ModeSticker(mode: mode),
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

final class _ModeSticker extends StatelessWidget {
  const _ModeSticker({required this.mode});

  final GameMode mode;

  @override
  Widget build(BuildContext context) {
    final palette = RhythmPalette.of(context);
    return DecoratedBox(
      decoration: ShapeDecoration(
        color: mode.tint(palette),
        shape: StadiumBorder(side: BorderSide(color: palette.ink, width: 3)),
        shadows: [BoxShadow(color: palette.ink, offset: const Offset(0, 4))],
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 6),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(mode.icon, size: 26, color: palette.ink),
            const SizedBox(width: 6),
            Text(
              mode.label(AppBrand.of(context).menu),
              style: RhythmType.display(26, color: palette.ink),
            ),
          ],
        ),
      ),
    );
  }
}
