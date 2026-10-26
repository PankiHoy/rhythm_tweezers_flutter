import 'package:flutter/material.dart';

import '../../../core/branding/app_brand.dart';
import '../../../core/ui/theme/rhythm_theme.dart';
import '../domain/game_mode.dart';
import 'mode_presentation.dart';

/// A round sticker with the mode's icon, ringed in ink like every badge.
///
/// [fill] defaults to the mode's tint; a level tile passes the colour of the
/// rank earned in that mode instead.
final class ModeBadge extends StatelessWidget {
  const ModeBadge({
    super.key,
    required this.mode,
    required this.diameter,
    this.fill,
    this.iconColor,
    this.raised = false,
  });

  final GameMode mode;
  final double diameter;
  final Color? fill;
  final Color? iconColor;

  /// Stands off the page with a solid ink shadow.
  final bool raised;

  @override
  Widget build(BuildContext context) {
    final palette = RhythmPalette.of(context);
    return Container(
      width: diameter,
      height: diameter,
      alignment: Alignment.center,
      decoration: ShapeDecoration(
        color: fill ?? mode.tint(palette),
        shape: CircleBorder(side: BorderSide(color: palette.ink, width: 3.5)),
        shadows: raised
            ? [BoxShadow(color: palette.ink, offset: const Offset(0, 4))]
            : null,
      ),
      child: Icon(
        mode.icon,
        size: diameter * 0.62,
        color: iconColor ?? palette.ink,
      ),
    );
  }
}

/// A pill naming the mode, with its icon, for title cards.
final class ModeTag extends StatelessWidget {
  const ModeTag({super.key, required this.mode});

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
