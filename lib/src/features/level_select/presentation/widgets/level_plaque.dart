import 'package:flutter/material.dart';

import '../../../../core/ui/theme/rhythm_theme.dart';

/// Round badge with the level's position in the catalog.
final class LevelNumberBadge extends StatelessWidget {
  const LevelNumberBadge({super.key, required this.number});

  final int number;

  @override
  Widget build(BuildContext context) {
    final palette = RhythmPalette.of(context);
    return Container(
      width: 44,
      height: 44,
      alignment: Alignment.center,
      decoration: ShapeDecoration(
        color: palette.surface,
        shape: CircleBorder(side: BorderSide(color: palette.ink, width: 3.5)),
      ),
      child: Text('$number', style: RhythmType.display(24, color: palette.ink)),
    );
  }
}

/// Name plate under a tile: title plus best result or lock hint.
final class LevelPlaque extends StatelessWidget {
  const LevelPlaque({
    super.key,
    required this.title,
    required this.subtitle,
    required this.locked,
    required this.width,
    this.rank,
  });

  final String title;
  final String subtitle;

  /// Best rank label and colour, shown before the best score.
  final (String, Color)? rank;
  final bool locked;
  final double width;

  @override
  Widget build(BuildContext context) {
    final palette = RhythmPalette.of(context);
    return Container(
      width: width,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
      decoration: ShapeDecoration(
        color: locked ? palette.locked : palette.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(color: palette.ink, width: 3),
        ),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: RhythmType.display(22, color: palette.ink),
          ),
          if (subtitle.isNotEmpty)
            Text.rich(
              TextSpan(
                children: [
                  if (rank case (final label, final color))
                    TextSpan(
                      text: '$label  ',
                      style: RhythmType.display(16, color: color),
                    ),
                  TextSpan(text: subtitle),
                ],
              ),
              maxLines: 2,
              textAlign: TextAlign.center,
              style: RhythmType.body(13, color: palette.inkSoft, weight: 600),
            ),
        ],
      ),
    );
  }
}
