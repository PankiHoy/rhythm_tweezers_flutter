import 'package:flutter/material.dart';

import '../../../../core/audio/ui_audio.dart';
import '../../../../core/branding/app_brand.dart';
import '../../../../core/ui/theme/rhythm_theme.dart';
import '../../../../core/ui/widgets/chunky_button.dart';

/// Shown when a level could not be loaded or its audio could not start.
final class GameplayErrorView extends StatelessWidget {
  const GameplayErrorView({
    super.key,
    required this.message,
    required this.onRetry,
    required this.onExit,
  });

  final String? message;
  final VoidCallback onRetry;
  final VoidCallback onExit;

  @override
  Widget build(BuildContext context) {
    final palette = RhythmPalette.of(context);
    final copy = AppBrand.of(context).menu;
    return ColoredBox(
      color: palette.results,
      child: Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                message ?? 'Could not start the level',
                textAlign: TextAlign.center,
                style: RhythmType.body(20, color: palette.onResults),
              ),
              const SizedBox(height: 24),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  ChunkyButton(
                    label: copy.retry,
                    icon: Icons.refresh_rounded,
                    fontSize: 20,
                    onPressed: onRetry,
                  ),
                  const SizedBox(width: 14),
                  ChunkyButton(
                    label: copy.levels,
                    icon: Icons.grid_view_rounded,
                    tone: ChunkyButtonTone.accent,
                    fontSize: 20,
                    sound: UiSound.exitToLevels,
                    onPressed: onExit,
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
