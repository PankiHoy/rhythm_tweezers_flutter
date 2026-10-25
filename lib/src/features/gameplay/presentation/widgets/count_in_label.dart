import 'package:flutter/material.dart';

import '../../../../core/branding/app_brand.dart';
import '../../../../core/ui/theme/rhythm_theme.dart';
import '../../../../core/ui/widgets/outlined_text.dart';
import '../gameplay_state.dart';

/// READY / GO, following the voice cues the audio engine plays on the beat.
final class CountInLabel extends StatelessWidget {
  const CountInLabel({super.key, required this.cue});

  final CountInCue cue;

  @override
  Widget build(BuildContext context) {
    final palette = RhythmPalette.of(context);
    final copy = AppBrand.of(context).menu;
    return IgnorePointer(
      child: Center(
        child: OutlinedText(
          switch (cue) {
            CountInCue.ready => copy.countInReady,
            CountInCue.go => copy.countInGo,
          },
          style: RhythmType.display(72),
          fill: palette.surface,
          stroke: palette.ink,
          strokeWidth: 11,
        ),
      ),
    );
  }
}
