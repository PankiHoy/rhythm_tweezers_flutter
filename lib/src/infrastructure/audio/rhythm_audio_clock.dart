/// Maps the audio mixer's absolute clock to a position in the song.
///
/// A scheduled voice exists before it becomes audible, so its own stream
/// position cannot be used as the gameplay clock. This anchor instead uses
/// the same mixer clock that schedules the song and every automatic cue.
final class RhythmAudioClockAnchor {
  const RhythmAudioClockAnchor({
    required this.engineTime,
    required this.songPosition,
  });

  final Duration engineTime;
  final Duration songPosition;

  Duration songPositionAt(Duration currentEngineTime) {
    final elapsed = currentEngineTime - engineTime;
    if (elapsed <= Duration.zero) return songPosition;
    return songPosition + elapsed;
  }

  Duration engineTimeAt(Duration position) =>
      engineTime + (position - songPosition);
}
