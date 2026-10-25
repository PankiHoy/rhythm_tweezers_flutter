import '../../levels/domain/rhythm_chart.dart';

/// READY / GO timing locked to the song's beat grid.
///
/// The count-in lands on the beat that follows the (re)start point: GO one
/// step before it and READY two steps before, where a step is one beat, or
/// two when a single beat is too short for the voice cue. Offsets are
/// relative to the song-start moment, so the audio engine can place both
/// cues on its native timeline.
final class CountInPlan {
  const CountInPlan._({required this.step, required this.downbeat});

  factory CountInPlan.forTimeline(
    BeatTimeline timeline, {
    Duration from = Duration.zero,
    Duration minimumStep = const Duration(milliseconds: 400),
  }) {
    final fromBeat = timeline.beatAt(from);
    // A resume point sitting on a beat (within a millisecond) counts as it.
    final nextBeat = (fromBeat - 0.002).ceilToDouble();
    final downbeat = timeline.durationAtBeat(nextBeat) - from;
    final beat =
        timeline.durationAtBeat(nextBeat) -
        timeline.durationAtBeat(nextBeat - 1);
    var beats = 1;
    while (beat * beats < minimumStep) {
      beats *= 2;
    }
    return CountInPlan._(step: beat * beats, downbeat: downbeat);
  }

  /// Time between READY, GO, and the downbeat.
  final Duration step;

  /// Time from the song (re)start to the beat the count-in leads into.
  final Duration downbeat;

  /// How long before the song starts READY sounds (may be negative).
  Duration get readyBeforeStart => step * 2 - downbeat;

  /// How long before the song starts GO sounds (may be negative).
  Duration get goBeforeStart => step - downbeat;

  /// Song-start lead that keeps READY in the future on the audio clock.
  Duration leadWithMargin(Duration margin) {
    final needed = readyBeforeStart + margin;
    return needed > margin ? needed : margin;
  }
}
