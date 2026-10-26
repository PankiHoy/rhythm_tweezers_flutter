import 'package:flutter/material.dart';

import '../../../../core/skin/game_skin.dart';
import '../../../gameplay/presentation/rendering/vegetable_portrait_painter.dart';
import '../../../gameplay/presentation/widgets/vegetable_portrait.dart';
import '../../../levels/domain/game_mode.dart';
import '../../../levels/presentation/mode_badges.dart';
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
    OnboardingStep.curlyHairs => _stage(StagePreviewKind.curlyHairs, null),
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
          Positioned(
            right: -10,
            top: -12,
            child: Transform.rotate(
              angle: 0.12,
              child: ModeBadge(mode: mode, diameter: 56, raised: true),
            ),
          ),
      ],
    ),
  );
}
