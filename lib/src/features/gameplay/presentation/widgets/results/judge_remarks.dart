import 'package:flutter/material.dart';

import '../../../../../core/ui/theme/rhythm_theme.dart';

/// Pill naming who is judging the run.
final class JudgeNameTag extends StatelessWidget {
  const JudgeNameTag({super.key, required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    final palette = RhythmPalette.of(context);
    return DecoratedBox(
      decoration: ShapeDecoration(
        color: palette.surface,
        shape: const StadiumBorder(),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 26, vertical: 9),
        child: Text(
          label,
          style: RhythmType.display(19, color: palette.ink, weight: 600),
        ),
      ),
    );
  }
}

/// One remark, fading and sliding in as its turn comes.
final class JudgeRemarkLine extends StatelessWidget {
  const JudgeRemarkLine({
    super.key,
    required this.animation,
    required this.text,
    required this.color,
  });

  final Animation<double> animation;
  final String text;
  final Color color;

  @override
  Widget build(BuildContext context) => FadeTransition(
    opacity: animation,
    child: SlideTransition(
      position: Tween(
        begin: const Offset(0, 0.35),
        end: Offset.zero,
      ).animate(animation),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 7),
        child: Text(text, style: RhythmType.body(23, color: color)),
      ),
    ),
  );
}
