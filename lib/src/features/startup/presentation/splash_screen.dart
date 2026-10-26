import 'dart:async';

import 'package:flutter/material.dart';

import '../../../core/branding/app_brand.dart';
import '../../../core/ui/theme/rhythm_theme.dart';
import '../../../core/ui/widgets/chunky_button.dart';
import '../../../core/ui/widgets/onion_mascot.dart';
import '../../../core/ui/widgets/scenery.dart';
import '../../../core/ui/widgets/screen_frame.dart';
import '../../../core/ui/widgets/title_lockup.dart';
import '../application/app_startup.dart';

final class SplashScreen extends StatefulWidget {
  const SplashScreen({
    super.key,
    required this.startup,
    required this.onFinished,
  });

  final AppStartup startup;
  final VoidCallback onFinished;

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _entrance = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1100),
  )..forward();
  late final Animation<double> _logoScale = CurvedAnimation(
    parent: _entrance,
    curve: const Interval(0, 0.75, curve: Curves.elasticOut),
  );
  late final Animation<double> _mascot = CurvedAnimation(
    parent: _entrance,
    curve: const Interval(0.3, 1, curve: Curves.easeOutBack),
  );
  Object? _error;

  @override
  void initState() {
    super.initState();
    unawaited(_run());
  }

  Future<void> _run() async {
    try {
      await widget.startup.run();
      if (mounted) widget.onFinished();
    } catch (error) {
      if (mounted) setState(() => _error = error);
    }
  }

  void _retry() {
    setState(() => _error = null);
    unawaited(_run());
  }

  @override
  void dispose() {
    _entrance.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final palette = RhythmPalette.of(context);
    final brand = AppBrand.of(context);
    return Scaffold(
      backgroundColor: palette.skyTop,
      body: _Sky(
        child: ScreenFrame(
          child: Stack(
            children: [
              Center(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      ScaleTransition(
                        scale: _mascot,
                        child: OnionMascot(size: 150, halo: palette.surface),
                      ),
                      const SizedBox(width: 28),
                      ScaleTransition(
                        scale: _logoScale,
                        child: const TitleLockup(size: 78),
                      ),
                    ],
                  ),
                ),
              ),
              Align(
                // The disclaimer sits where the main menu shows it.
                alignment: _error == null
                    ? Alignment.bottomLeft
                    : Alignment.bottomCenter,
                child: _error == null
                    ? Text(
                        brand.disclaimer,
                        style: RhythmType.body(11, color: palette.inkSoft),
                      )
                    : Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            brand.menu.levelsUnavailable,
                            style: RhythmType.body(18, color: palette.ink),
                          ),
                          const SizedBox(width: 16),
                          ChunkyButton(
                            label: brand.menu.retry,
                            icon: Icons.refresh_rounded,
                            fontSize: 18,
                            onPressed: _retry,
                          ),
                        ],
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

final class _Sky extends StatelessWidget {
  const _Sky({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) =>
      Stack(fit: StackFit.expand, children: [const SkyBackdrop(), child]);
}
