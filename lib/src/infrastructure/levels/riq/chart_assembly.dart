import '../../../features/levels/domain/rhythm_chart.dart';

/// Title used when an archive does not name its chart.
const fallbackChartTitle = 'Rhythm Tweezers';

/// Builds the hairs of a chart with chart-wide ids in authoring order.
///
/// Hold lengths are filled in by [withLongHoldBeats] once the chart's grid
/// is known.
final class HairCueFactory {
  int _nextId = 0;

  /// Number of cues created so far.
  int get count => _nextId;

  HairCue create({
    required int sectionIndex,
    required int localIndex,
    required double growBeat,
    required double patternLength,
    required int track,
    required bool isLong,
  }) => HairCue(
    id: _nextId++,
    sectionIndex: sectionIndex,
    localIndex: localIndex,
    growBeat: growBeat,
    targetBeat: growBeat + patternLength,
    track: track,
    kind: isLong ? HairKind.long : HairKind.short,
  );
}

/// Finds the coarsest musical grid (up to 1/64 beat) that contains every
/// section-local cue. Testing rational grids avoids decimal approximations
/// such as 0.333333 collapsing the inferred tick to one microbeat.
double inferTickBeats(List<RhythmSection> sections) {
  const finestDenominator = 64;
  const tolerance = 0.00001;
  final values = <double>[
    for (final section in sections) ...[
      section.patternLength,
      for (final cue in section.hairs) cue.growBeat - section.startBeat,
    ],
  ];
  for (var denominator = 1; denominator <= finestDenominator; denominator++) {
    final step = 1 / denominator;
    final allAligned = values.every((value) {
      final gridPosition = value / step;
      return (gridPosition - gridPosition.round()).abs() <= tolerance;
    });
    if (allAligned) return step;
  }
  return 1 / finestDenominator;
}

/// Copies [sections], giving every curly hair its hold length.
List<RhythmSection> withLongHoldBeats(
  List<RhythmSection> sections,
  double longHoldBeats,
) => List.unmodifiable([
  for (final section in sections)
    RhythmSection(
      index: section.index,
      startBeat: section.startBeat,
      patternLength: section.patternLength,
      vegetableType: section.vegetableType,
      completionCueBeat: section.authoredCompletionCueBeat,
      hairs: [
        for (final cue in section.hairs)
          HairCue(
            id: cue.id,
            sectionIndex: cue.sectionIndex,
            localIndex: cue.localIndex,
            growBeat: cue.growBeat,
            targetBeat: cue.targetBeat,
            track: cue.track,
            kind: cue.kind,
            holdBeats: cue.isLong ? longHoldBeats : 0,
          ),
      ],
    ),
]);
