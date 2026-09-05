import '../../features/levels/domain/rhythm_chart.dart';

enum RhythmAudioEventType { hairSet, longHairSet, sectionEnd }

final class RhythmAudioEvent {
  const RhythmAudioEvent({
    required this.type,
    required this.beat,
    required this.position,
    this.duration,
  });

  final RhythmAudioEventType type;
  final double beat;
  final Duration position;

  /// A null duration lets a preloaded source play to its natural end.
  final Duration? duration;
}

/// An immutable, audio-clock-ready representation of every automatic sound.
///
/// Building this once keeps chart parsing and Flutter frames out of the
/// real-time playback path. The native mixer only receives absolute times.
final class RhythmAudioSchedule {
  RhythmAudioSchedule._(this.events);

  factory RhythmAudioSchedule.fromChart(RhythmChart chart) {
    final events =
        <RhythmAudioEvent>[
          for (final cue in chart.hairs)
            RhythmAudioEvent(
              type: cue.isLong
                  ? RhythmAudioEventType.longHairSet
                  : RhythmAudioEventType.hairSet,
              beat: cue.growBeat,
              position: chart.timeline.durationAtBeat(cue.growBeat),
              duration: _tickDurationAt(chart, cue.growBeat),
            ),
          for (final section in chart.sections)
            RhythmAudioEvent(
              type: RhythmAudioEventType.sectionEnd,
              beat: section.completionCueBeat,
              position: chart.timeline.durationAtBeat(
                section.completionCueBeat,
              ),
            ),
        ]..sort((left, right) {
          final byPosition = left.position.compareTo(right.position);
          if (byPosition != 0) return byPosition;
          return left.type.index.compareTo(right.type.index);
        });
    return RhythmAudioSchedule._(List.unmodifiable(events));
  }

  final List<RhythmAudioEvent> events;

  static Duration _tickDurationAt(RhythmChart chart, double beat) =>
      chart.timeline.durationAtBeat(beat + chart.tickBeats) -
      chart.timeline.durationAtBeat(beat);
}
