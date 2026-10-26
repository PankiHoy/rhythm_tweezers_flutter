import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../../core/audio/ui_audio.dart';
import '../../../../core/branding/app_brand.dart';
import '../../../../core/skin/game_skin.dart';
import '../../../../core/ui/theme/rhythm_theme.dart';
import '../../../../core/ui/widgets/chunky_button.dart';
import '../../../../core/ui/widgets/outlined_text.dart';
import '../onboarding_step.dart';
import 'onboarding_illustration.dart';

/// One explainer page: a picture beside a title, a short text bubble, and
/// the button onwards. The scenery behind it belongs to the screen, so only
/// this content changes from page to page.
final class OnboardingCard extends StatelessWidget {
  const OnboardingCard({
    super.key,
    required this.step,
    required this.onNext,
    required this.sprites,
  });

  final OnboardingStep step;
  final StageSpriteSet sprites;
  final VoidCallback onNext;

  @override
  Widget build(BuildContext context) {
    final palette = RhythmPalette.of(context);
    final copy = AppBrand.of(context).onboarding;
    final (title, body) = switch (step) {
      OnboardingStep.welcome => (copy.welcomeTitle, copy.welcomeBody),
      OnboardingStep.shortHairs => (copy.shortTitle, copy.shortBody),
      OnboardingStep.curlyHairs => (copy.curlyTitle, copy.curlyBody),
      OnboardingStep.normalMode => (copy.normalTitle, copy.normalBody),
      OnboardingStep.hardMode => (copy.hardTitle, copy.hardBody),
      OnboardingStep.remember => (copy.rememberTitle, copy.rememberBody),
      OnboardingStep.ready => (copy.readyTitle, copy.readyBody),
    };

    return LayoutBuilder(
      builder: (context, constraints) => Row(
        children: [
          SizedBox(
            width: constraints.maxWidth * 0.42,
            child: Center(
              child: OnboardingIllustration(
                step: step,
                size: math.min(
                  constraints.maxWidth * 0.4,
                  constraints.maxHeight * 0.8,
                ),
                sprites: sprites,
              ),
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Transform.rotate(
                    angle: -0.03,
                    child: OutlinedText(
                      title,
                      style: RhythmType.display(54),
                      fill: palette.titleFill,
                      stroke: palette.titleStroke,
                      strokeWidth: 9,
                      halo: palette.titleHalo,
                      haloWidth: 4,
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                DecoratedBox(
                  decoration: ShapeDecoration(
                    color: palette.surface,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(20),
                      side: BorderSide(color: palette.ink, width: 3),
                    ),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(20, 14, 20, 14),
                    child: Text(
                      body,
                      style: RhythmType.body(
                        19,
                        color: palette.ink,
                        weight: 600,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                ChunkyButton(
                  label: step.isLast ? copy.letsGo : copy.next,
                  icon: step.isLast
                      ? Icons.play_arrow_rounded
                      : Icons.arrow_forward_rounded,
                  tone: ChunkyButtonTone.accent,
                  fontSize: 24,
                  // Each Next is one note higher, so paging through plays a
                  // rising run that Let's go finishes.
                  sound: UiSound.levelStart,
                  soundStep: step.isLast ? null : step.index,
                  onPressed: onNext,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
