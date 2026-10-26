import 'package:flutter/material.dart';

import '../../../../core/audio/ui_audio.dart';
import '../../../../core/branding/app_brand.dart';
import '../../../../core/ui/theme/rhythm_theme.dart';
import '../../../../core/ui/widgets/chunky_button.dart';
import '../../../../core/ui/widgets/outlined_text.dart';
import '../../../../core/ui/widgets/screen_frame.dart';

/// Corner button that pauses a running level.
final class PauseButton extends StatelessWidget {
  const PauseButton({super.key, required this.onPause});

  final VoidCallback onPause;

  @override
  Widget build(BuildContext context) => ScreenFrame(
    child: Align(
      alignment: Alignment.topRight,
      child: ChunkyButton.icon(
        label: AppBrand.of(context).menu.paused,
        icon: Icons.pause_rounded,
        // No UI clicks while the song is playing.
        sound: null,
        onPressed: onPause,
      ),
    ),
  );
}

/// Scrim over a paused level: resume, restart, or leave.
final class PauseMenu extends StatelessWidget {
  const PauseMenu({
    super.key,
    required this.onResume,
    required this.onReplay,
    required this.onExit,
  });

  final VoidCallback onResume;
  final VoidCallback onReplay;
  final VoidCallback onExit;

  @override
  Widget build(BuildContext context) {
    final palette = RhythmPalette.of(context);
    final copy = AppBrand.of(context).menu;
    return ColoredBox(
      color: palette.scrim,
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            OutlinedText(
              copy.paused,
              style: RhythmType.display(56),
              fill: palette.surface,
              stroke: palette.ink,
              strokeWidth: 9,
            ),
            const SizedBox(height: 22),
            ChunkyButton(
              label: copy.resume,
              icon: Icons.play_arrow_rounded,
              tone: ChunkyButtonTone.accent,
              fontSize: 26,
              sound: UiSound.resume,
              onPressed: onResume,
            ),
            const SizedBox(height: 14),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                ChunkyButton(
                  label: copy.retry,
                  icon: Icons.replay_rounded,
                  fontSize: 20,
                  onPressed: onReplay,
                ),
                const SizedBox(width: 14),
                ChunkyButton(
                  label: copy.levels,
                  icon: Icons.grid_view_rounded,
                  fontSize: 20,
                  sound: UiSound.exitToLevels,
                  onPressed: onExit,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
