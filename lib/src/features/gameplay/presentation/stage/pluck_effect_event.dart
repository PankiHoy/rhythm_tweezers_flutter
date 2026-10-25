import 'package:flutter/foundation.dart';

import '../../../levels/domain/rhythm_chart.dart';

/// One-frame pluck burst, frozen where the hit happened.
@immutable
final class PluckEffectEvent {
  const PluckEffectEvent({
    required this.serial,
    required this.cue,
    required this.jawBeat,
    required this.pullProgress,
  });

  /// Grows with every pluck of the screen's lifetime, across retries.
  final int serial;
  final HairCue cue;
  final double jawBeat;
  final double pullProgress;
}
