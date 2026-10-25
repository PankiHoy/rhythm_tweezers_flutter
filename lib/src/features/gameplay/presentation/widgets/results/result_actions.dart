import 'package:flutter/material.dart';

import '../../../../../core/audio/ui_audio.dart';
import '../../../../../core/ui/theme/rhythm_theme.dart';
import '../../../../../core/ui/widgets/chunky_button.dart';

/// Retry and exit buttons, under a banner when the result unlocked a level.
final class ResultActions extends StatelessWidget {
  const ResultActions({
    super.key,
    required this.enabled,
    required this.unlockedBanner,
    required this.retryLabel,
    required this.exitLabel,
    required this.onRetry,
    required this.onExit,
  });

  final Animation<double> enabled;
  final String? unlockedBanner;
  final String retryLabel;
  final String exitLabel;
  final VoidCallback onRetry;
  final VoidCallback onExit;

  @override
  Widget build(BuildContext context) {
    final palette = RhythmPalette.of(context);
    final banner = unlockedBanner;
    // Buttons ignore taps until they are visible so a skip tap cannot land
    // on them by accident.
    return AnimatedBuilder(
      animation: enabled,
      builder: (context, child) =>
          IgnorePointer(ignoring: enabled.value < 1, child: child),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (banner != null) ...[
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.lock_open_rounded,
                  color: palette.rankPerfect,
                  size: 24,
                ),
                const SizedBox(width: 8),
                Text(
                  banner,
                  style: RhythmType.display(
                    20,
                    color: palette.rankPerfect,
                    weight: 600,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
          ],
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              ChunkyButton(
                label: retryLabel,
                icon: Icons.replay_rounded,
                fontSize: 20,
                onPressed: onRetry,
              ),
              const SizedBox(width: 14),
              ChunkyButton(
                label: exitLabel,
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
    );
  }
}
