import 'package:flutter_test/flutter_test.dart';
import 'package:rhythm_tweezers/src/features/gameplay/domain/cue_tone_sequence.dart';
import 'package:rhythm_tweezers/src/features/levels/domain/rhythm_chart.dart';

void main() {
  test('pluck tones rise on adjacent ticks and reset after an empty tick', () {
    const targets = [4.0, 4.25, 4.5, 5.0, 5.25];
    final hairs = [
      for (var index = 0; index < targets.length; index++)
        HairCue(
          id: index,
          sectionIndex: 0,
          localIndex: index,
          growBeat: targets[index] - 4,
          targetBeat: targets[index],
          track: 0,
        ),
    ];
    final chart = RhythmChart(
      title: 'Tone sequence',
      timeline: BeatTimeline(const [TempoPoint(beat: 0, bpm: 120)]),
      sections: [
        RhythmSection(index: 0, startBeat: 0, patternLength: 4, hairs: hairs),
      ],
      endBeat: 8,
      tickBeats: 0.25,
    );
    final sequence = buildCueToneSequence(chart);

    expect([for (final cue in hairs) sequence[cue.id]], [0, 1, 2, 0, 1]);
  });

  test('pluck tones stay on sample eight for longer runs', () {
    final hairs = [
      for (var index = 0; index < 11; index++)
        HairCue(
          id: index,
          sectionIndex: 0,
          localIndex: index,
          growBeat: index * 0.25,
          targetBeat: 4 + index * 0.25,
          track: 0,
        ),
    ];
    final chart = RhythmChart(
      title: 'Long tone sequence',
      timeline: BeatTimeline(const [TempoPoint(beat: 0, bpm: 120)]),
      sections: [
        RhythmSection(index: 0, startBeat: 0, patternLength: 4, hairs: hairs),
      ],
      endBeat: 8,
      tickBeats: 0.25,
    );

    expect(
      [for (final cue in hairs) buildCueToneSequence(chart)[cue.id]],
      [0, 1, 2, 3, 4, 5, 6, 7, 7, 7, 7],
    );
  });
}
