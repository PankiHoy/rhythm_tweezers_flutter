import 'package:flutter/material.dart';

import '../../../../core/skin/game_skin.dart';
import '../../../../core/ui/theme/rhythm_theme.dart';
import '../../../gameplay/presentation/rendering/vegetable_portrait_painter.dart';
import '../../../gameplay/presentation/widgets/vegetable_portrait.dart';
import '../../../levels/domain/game_mode.dart';
import '../../../levels/presentation/mode_presentation.dart';
import '../onboarding_step.dart';
import 'stage_preview.dart';

/// The picture beside each explainer card, all from the skin's sprites: the
/// greeting vegetable on the welcome and closing cards, and a live stage on
/// the others.
final class OnboardingIllustration extends StatelessWidget {
  const OnboardingIllustration({
    super.key,
    required this.step,
    required this.size,
    required this.sprites,
  });

  final OnboardingStep step;

  /// Longest side the illustration may take.
  final double size;
  final StageSpriteSet sprites;

  @override
  Widget build(BuildContext context) => switch (step) {
    OnboardingStep.shortHairs => _stage(StagePreviewKind.shortHairs, null),
    OnboardingStep.curlyHairs => _stage(StagePreviewKind.curlyHair, null),
    OnboardingStep.normalMode => _stage(
      StagePreviewKind.normal,
      GameMode.normal,
    ),
    OnboardingStep.hardMode => _stage(StagePreviewKind.hard, GameMode.hard),
    OnboardingStep.remember => _stage(StagePreviewKind.remember, null),
    _ => VegetablePortrait(
      size: Size.square(size),
      expression: PortraitExpression.happy,
    ),
  };

  Widget _stage(StagePreviewKind kind, GameMode? mode) => SizedBox(
    width: size,
    child: Stack(
      clipBehavior: Clip.none,
      children: [
        StagePreview(kind: kind, sprites: sprites),
        if (mode != null)
          Positioned(right: -10, top: -12, child: _ModeSticker(mode: mode)),
      ],
    ),
  );
}

final class _ModeSticker extends StatelessWidget {
  const _ModeSticker({required this.mode});

  final GameMode mode;

  @override
  Widget build(BuildContext context) {
    final palette = RhythmPalette.of(context);
    return Transform.rotate(
      angle: 0.12,
      child: Container(
        width: 56,
        height: 56,
        alignment: Alignment.center,
        decoration: ShapeDecoration(
          color: mode.tint(palette),
          shape: CircleBorder(side: BorderSide(color: palette.ink, width: 3.5)),
          shadows: [BoxShadow(color: palette.ink, offset: const Offset(0, 4))],
        ),
        child: Icon(mode.icon, size: 34, color: palette.ink),
      ),
    );
  }
}
