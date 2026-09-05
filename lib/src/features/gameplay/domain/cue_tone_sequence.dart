import '../../levels/domain/rhythm_chart.dart';

/// Assigns an ascending pluck tone inside every uninterrupted hair run.
///
/// A run continues only when the next authored hair occupies the immediately
/// following chart tick. Any empty tick resets the next hair to tone zero.
Map<int, int> buildCueToneSequence(RhythmChart chart) {
  const epsilon = 0.00001;
  const lastSuppliedTone = 7;
  final result = <int, int>{};

  for (final section in chart.sections) {
    final ordered = section.hairs.toList()
      ..sort((left, right) {
        final byBeat = left.targetBeat.compareTo(right.targetBeat);
        return byBeat != 0
            ? byBeat
            : left.localIndex.compareTo(right.localIndex);
      });
    HairCue? previous;
    var tone = 0;
    for (final cue in ordered) {
      final gap = previous == null
          ? double.infinity
          : cue.targetBeat - previous.targetBeat;
      tone = (gap - chart.tickBeats).abs() <= epsilon
          ? (tone + 1).clamp(0, lastSuppliedTone)
          : 0;
      result[cue.id] = tone;
      previous = cue;
    }
  }

  return Map.unmodifiable(result);
}
