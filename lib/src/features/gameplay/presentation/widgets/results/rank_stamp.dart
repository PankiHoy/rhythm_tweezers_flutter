import 'package:flutter/material.dart';

import '../../../../../core/ui/theme/rhythm_theme.dart';
import '../../../../../core/ui/widgets/outlined_text.dart';

/// The rank, stamped at an angle over a score pill; a perfect adds stars.
final class RankStamp extends StatelessWidget {
  const RankStamp({
    super.key,
    required this.label,
    required this.color,
    required this.perfect,
    required this.footer,
  });

  final String label;
  final Color color;
  final bool perfect;
  final String footer;

  @override
  Widget build(BuildContext context) {
    final palette = RhythmPalette.of(context);
    final stamp = OutlinedText(
      label,
      style: RhythmType.display(76),
      fill: color,
      stroke: palette.ink,
      strokeWidth: 10,
      halo: palette.surface,
      haloWidth: 5,
    );
    return Transform.rotate(
      angle: -0.06,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          if (perfect)
            Stack(
              clipBehavior: Clip.none,
              children: [
                stamp,
                Positioned(left: -30, top: -12, child: _Star(color: color)),
                Positioned(right: -22, bottom: -4, child: _Star(color: color)),
              ],
            )
          else
            stamp,
          const SizedBox(height: 4),
          DecoratedBox(
            decoration: ShapeDecoration(
              color: color,
              shape: StadiumBorder(
                side: BorderSide(color: palette.ink, width: 2.5),
              ),
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 4),
              child: Text(
                footer,
                style: RhythmType.display(18, color: palette.ink, weight: 600),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

final class _Star extends StatelessWidget {
  const _Star({required this.color});

  final Color color;

  @override
  Widget build(BuildContext context) {
    final palette = RhythmPalette.of(context);
    return Stack(
      alignment: Alignment.center,
      children: [
        Icon(Icons.star_rounded, size: 44, color: palette.surface),
        Icon(Icons.star_rounded, size: 34, color: color),
      ],
    );
  }
}
