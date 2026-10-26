import 'dart:async';

import 'package:flutter/material.dart';

import '../../../core/audio/ui_audio.dart';
import '../../../core/branding/app_brand.dart';
import '../../../core/skin/game_skin.dart';
import '../../../core/ui/theme/rhythm_theme.dart';
import '../../../core/ui/widgets/chunky_button.dart';
import '../../../core/ui/widgets/scenery.dart';
import 'onboarding_step.dart';
import 'widgets/onboarding_card.dart';

/// Walks a new player through illustrated [OnboardingStep] cards.
///
/// The sky, hills, Skip button, and page dots stay put; only the card
/// content slides from page to page. Heading for the level list, the screen
/// first fades into that list's backdrop, so the next screen can appear
/// without a transition of its own.
final class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({
    super.key,
    required this.sprites,
    required this.onFinished,
    required this.onSkipped,
    this.skipLeadsToLevels = false,
  });

  final StageSpriteSet sprites;

  /// "Let's go!" on the last card; always leads to the level list.
  final VoidCallback onFinished;
  final VoidCallback onSkipped;

  /// Whether Skip also leads to the level list rather than back.
  final bool skipLeadsToLevels;

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen>
    with SingleTickerProviderStateMixin {
  static const _pageTurn = Duration(milliseconds: 380);

  var _step = OnboardingStep.welcome;
  var _leaving = false;
  late final AnimationController _exit = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 320),
  );
  var _musicRequested = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_musicRequested) return;
    _musicRequested = true;
    UiAudioScope.of(context).resumeMenuMusic();
  }

  void _advance() {
    final next = _step.next;
    if (next == null) {
      unawaited(_leave(widget.onFinished, toLevels: true));
    } else if (!_leaving) {
      setState(() => _step = next);
    }
  }

  void _skip() =>
      unawaited(_leave(widget.onSkipped, toLevels: widget.skipLeadsToLevels));

  /// Leaves once. On the way to the level list the screen fades into its
  /// backdrop first; on the way back the route's own fade is enough.
  Future<void> _leave(VoidCallback callback, {required bool toLevels}) async {
    if (_leaving) return;
    _leaving = true;
    if (toLevels) {
      try {
        await _exit.forward();
      } on TickerCanceled {
        return;
      }
    }
    if (mounted) callback();
  }

  @override
  void dispose() {
    _exit.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final copy = AppBrand.of(context).onboarding;
    return Scaffold(
      backgroundColor: RhythmPalette.of(context).skyTop,
      body: Stack(
        fit: StackFit.expand,
        children: [
          const SkyBackdrop(),
          const GardenHill.back(),
          const GardenHill.front(),
          SafeArea(
            minimum: const EdgeInsets.fromLTRB(32, 16, 32, 14),
            child: Stack(
              children: [
                AnimatedSwitcher(
                  duration: _pageTurn,
                  switchInCurve: Curves.easeOutCubic,
                  switchOutCurve: Curves.easeInCubic,
                  transitionBuilder: _pageTransition,
                  child: OnboardingCard(
                    key: ValueKey(_step),
                    step: _step,
                    onNext: _advance,
                    sprites: widget.sprites,
                  ),
                ),
                if (!_step.isLast)
                  Align(
                    alignment: Alignment.topRight,
                    child: ChunkyButton(
                      label: copy.skip,
                      icon: Icons.fast_forward_rounded,
                      fontSize: 16,
                      sound: UiSound.back,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 18,
                        vertical: 8,
                      ),
                      onPressed: _skip,
                    ),
                  ),
                Align(
                  alignment: Alignment.bottomRight,
                  child: _StepDots(current: _step),
                ),
              ],
            ),
          ),
          // The level list's backdrop, faded in on the way there.
          IgnorePointer(
            ignoring: !_leaving,
            child: FadeTransition(
              opacity: _exit,
              child: const StripeBackdrop(),
            ),
          ),
        ],
      ),
    );
  }

  /// The incoming page slides in from the right as the outgoing one fades.
  static Widget _pageTransition(Widget child, Animation<double> animation) =>
      FadeTransition(
        opacity: animation,
        child: SlideTransition(
          position: Tween(
            begin: const Offset(0.06, 0),
            end: Offset.zero,
          ).animate(animation),
          child: child,
        ),
      );
}

/// One dot per step, the current one filled.
final class _StepDots extends StatelessWidget {
  const _StepDots({required this.current});

  final OnboardingStep current;

  @override
  Widget build(BuildContext context) {
    final palette = RhythmPalette.of(context);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (final step in OnboardingStep.values)
          AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            width: 12,
            height: 12,
            margin: const EdgeInsets.symmetric(horizontal: 4),
            decoration: ShapeDecoration(
              color: step == current ? palette.accent : palette.surface,
              shape: CircleBorder(
                side: BorderSide(color: palette.ink, width: 2),
              ),
            ),
          ),
      ],
    );
  }
}
