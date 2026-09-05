import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:rhythm_tweezers/src/domain/rhythm/remember_cover_sequence.dart';
import 'package:rhythm_tweezers/src/domain/rhythm/rhythm_chart.dart';

void main() {
  test('remember covers are sparse and alternate full with partial', () {
    final sections = [
      for (var index = 0; index < 18; index++)
        RhythmSection(
          index: index,
          startBeat: index * 8,
          patternLength: 4,
          hairs: [
            HairCue(
              id: index,
              sectionIndex: index,
              localIndex: 0,
              growBeat: index * 8,
              targetBeat: index * 8 + 4,
              track: 0,
            ),
          ],
        ),
    ];
    final chart = RhythmChart(
      title: 'Remember',
      timeline: BeatTimeline(const [TempoPoint(beat: 0, bpm: 120)]),
      sections: sections,
      endBeat: sections.last.endBeat,
    );

    final sequence = buildRememberCoverSequence(chart, random: math.Random(7));
    final covered = sections
        .where((section) => sequence[section.index] != RememberCoverMode.none)
        .toList();

    expect(sequence[0], RememberCoverMode.none);
    expect(sequence[1], RememberCoverMode.none);
    expect(covered, isNotEmpty);
    expect(
      covered.any(
        (section) => sequence[section.index] == RememberCoverMode.full,
      ),
      isTrue,
    );
    expect(
      covered.any((section) {
        final mode = sequence[section.index];
        return mode == RememberCoverMode.left ||
            mode == RememberCoverMode.right;
      }),
      isTrue,
    );
    for (var index = 1; index < covered.length; index++) {
      expect(covered[index].index - covered[index - 1].index, greaterThan(1));
    }
  });

  test('empty sections are never covered', () {
    final chart = RhythmChart(
      title: 'Empty',
      timeline: BeatTimeline(const [TempoPoint(beat: 0, bpm: 120)]),
      sections: [
        RhythmSection(index: 0, startBeat: 0, patternLength: 4, hairs: []),
      ],
      endBeat: 8,
    );

    final sequence = buildRememberCoverSequence(chart, random: math.Random(1));

    expect(sequence[0], RememberCoverMode.none);
  });
}
