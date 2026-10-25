import 'package:rhythm_tweezers/src/features/levels/domain/rhythm_chart.dart';

/// 120 BPM: one beat is 500 ms.
BeatTimeline steadyTimeline({double bpm = 120}) =>
    BeatTimeline([TempoPoint(beat: 0, bpm: bpm)]);

/// A hair that grows [growBeat] into its section's pattern and is answered
/// one [patternLength] later.
HairCue hairCue({
  required int id,
  required double growBeat,
  int sectionIndex = 0,
  int localIndex = 0,
  double patternLength = 4,
  HairKind kind = HairKind.short,
  double holdBeats = 0,
}) => HairCue(
  id: id,
  sectionIndex: sectionIndex,
  localIndex: localIndex,
  growBeat: growBeat,
  targetBeat: growBeat + patternLength,
  track: 0,
  kind: kind,
  holdBeats: holdBeats,
);

/// Eight-beat sections laid end to end from beat zero; `hairsBySection[i]`
/// lists the grow offsets (in beats) inside section `i`.
RhythmChart chartWithSections(
  List<List<double>> hairsBySection, {
  double tickBeats = 0.25,
  double? endBeat,
  BeatTimeline? timeline,
}) {
  var nextId = 0;
  final sections = [
    for (var index = 0; index < hairsBySection.length; index++)
      RhythmSection(
        index: index,
        startBeat: index * 8.0,
        patternLength: 4,
        hairs: [
          for (final (localIndex, offset) in hairsBySection[index].indexed)
            hairCue(
              id: nextId++,
              sectionIndex: index,
              localIndex: localIndex,
              growBeat: index * 8.0 + offset,
            ),
        ],
      ),
  ];
  return RhythmChart(
    title: 'Fixture',
    timeline: timeline ?? steadyTimeline(),
    sections: sections,
    endBeat: endBeat ?? hairsBySection.length * 8.0,
    tickBeats: tickBeats,
  );
}

/// One section with a single curly hair on beat 4, held for half a beat.
RhythmChart curlyHairChart() => RhythmChart(
  title: 'Curly',
  timeline: steadyTimeline(),
  sections: [
    RhythmSection(
      index: 0,
      startBeat: 0,
      patternLength: 4,
      hairs: [hairCue(id: 0, growBeat: 0, kind: HairKind.long, holdBeats: 0.5)],
    ),
  ],
  endBeat: 8,
  tickBeats: 0.25,
);
