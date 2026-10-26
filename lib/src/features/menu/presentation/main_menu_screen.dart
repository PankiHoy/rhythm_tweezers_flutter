import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../core/audio/ui_audio.dart';
import '../../../core/branding/app_brand.dart';
import '../../../core/ui/theme/rhythm_theme.dart';
import '../../../core/ui/widgets/chunky_button.dart';
import '../../../core/ui/widgets/scenery.dart';
import '../../../core/ui/widgets/title_lockup.dart';
import '../../gameplay/presentation/rendering/vegetable_portrait_painter.dart';
import '../../gameplay/presentation/widgets/vegetable_portrait.dart';

/// Title-card main menu: sky, a garden bed of the skin's vegetables bobbing
/// to the beat, and the logo with a Play sticker; a small corner button
/// replays the onboarding.
final class MainMenuScreen extends StatefulWidget {
  const MainMenuScreen({
    super.key,
    required this.onPlay,
    required this.onHowToPlay,
  });

  final VoidCallback onPlay;
  final VoidCallback onHowToPlay;

  @override
  State<MainMenuScreen> createState() => _MainMenuScreenState();
}

class _MainMenuScreenState extends State<MainMenuScreen>
    with TickerProviderStateMixin {
  late final AnimationController _entrance = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 800),
  )..forward();

  /// One bar of four hops at 100 BPM. Only transforms change per frame; the
  /// ticker is muted automatically while another route covers the menu.
  late final AnimationController _beat = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2400),
  )..repeat();

  late final Animation<Offset> _logoDrop = Tween(
    begin: const Offset(0, -0.5),
    end: Offset.zero,
  ).animate(CurvedAnimation(parent: _entrance, curve: Curves.easeOutBack));
  late final Animation<double> _buttonPop = CurvedAnimation(
    parent: _entrance,
    curve: const Interval(0.35, 1, curve: Curves.elasticOut),
  );

  var _musicRequested = false;

  /// Requested once per mount. Later dependency changes (e.g. a rotation
  /// while a level covers this screen) must not restart the menu loop.
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_musicRequested) return;
    _musicRequested = true;
    UiAudioScope.of(context).resumeMenuMusic();
  }

  @override
  void dispose() {
    _entrance.dispose();
    _beat.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final palette = RhythmPalette.of(context);
    final brand = AppBrand.of(context);
    return Scaffold(
      backgroundColor: palette.skyTop,
      body: LayoutBuilder(
        builder: (context, constraints) {
          final size = constraints.biggest;
          final portrait = Size.square(size.height * 0.36);
          return Stack(
            fit: StackFit.expand,
            children: [
              const SkyBackdrop(),
              const GardenHill.back(),
              for (var index = 0; index < 3; index++)
                Positioned(
                  left: size.width * (0.56 + index * 0.16) - portrait.width / 2,
                  top: size.height * 0.86 - portrait.height,
                  child: _HoppingVegetable(
                    beat: _beat,
                    index: index,
                    size: portrait,
                  ),
                ),
              const GardenHill.front(),
              SafeArea(
                minimum: const EdgeInsets.fromLTRB(36, 18, 36, 10),
                child: Stack(
                  children: [
                    Align(
                      alignment: const Alignment(-1, -0.85),
                      child: SlideTransition(
                        position: _logoDrop,
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: TitleLockup(
                            size: math.min(size.height * 0.17, 84),
                          ),
                        ),
                      ),
                    ),
                    Align(
                      alignment: const Alignment(-0.82, 0.42),
                      child: ScaleTransition(
                        scale: _buttonPop,
                        child: Transform.rotate(
                          angle: -0.04,
                          child: ChunkyButton(
                            label: brand.menu.play,
                            icon: Icons.play_arrow_rounded,
                            tone: ChunkyButtonTone.accent,
                            fontSize: 32,
                            sound: UiSound.confirm,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 46,
                              vertical: 14,
                            ),
                            onPressed: widget.onPlay,
                          ),
                        ),
                      ),
                    ),
                    Align(
                      alignment: Alignment.topRight,
                      child: FadeTransition(
                        opacity: _entrance,
                        child: ChunkyButton(
                          label: brand.menu.howToPlay,
                          icon: Icons.school_rounded,
                          fontSize: 17,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 18,
                            vertical: 9,
                          ),
                          onPressed: widget.onHowToPlay,
                        ),
                      ),
                    ),
                    Align(
                      alignment: Alignment.bottomLeft,
                      child: Text(
                        brand.disclaimer,
                        style: RhythmType.body(11, color: palette.surface),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

/// Hops on every beat, each vegetable a quarter-beat behind the previous.
final class _HoppingVegetable extends StatelessWidget {
  const _HoppingVegetable({
    required this.beat,
    required this.index,
    required this.size,
  });

  final Animation<double> beat;
  final int index;
  final Size size;

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: beat,
    // Each vegetable in the bed wears its own face.
    child: VegetablePortrait(
      size: size,
      vegetable: index,
      expression:
          PortraitExpression.values[index % PortraitExpression.values.length],
    ),
    builder: (context, child) {
      final phase = (beat.value * 4 - index * 0.25) % 1;
      final hop = math.sin(phase * math.pi);
      return Transform(
        alignment: Alignment.bottomCenter,
        transform: Matrix4.identity()
          ..translateByDouble(0, -hop * size.height * 0.1, 0, 1)
          ..scaleByDouble(1 - hop * 0.03, 1 + hop * 0.04, 1, 1),
        child: child,
      );
    },
  );
}
