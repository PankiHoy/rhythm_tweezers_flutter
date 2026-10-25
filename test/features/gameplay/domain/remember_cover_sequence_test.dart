import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:rhythm_tweezers/src/features/gameplay/domain/remember_cover_sequence.dart';
import 'package:rhythm_tweezers/src/features/levels/domain/rhythm_chart.dart';

void main() {
  test('remember covers are sparse and alternate full with partial', () {
    final sections = [
      for (var index = 0; index < 18; index++)
        _section(index, const [0, 0.5, 1, 2, 2.5, 3]),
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

  test('halves with two or fewer hairs are never covered', () {
    final sections = [
      for (var index = 0; index < 12; index++)
        _section(index, const [0, 1, 2, 3]),
    ];
    final sequence = buildRememberCoverSequence(
      _chart(sections),
      random: math.Random(4),
    );

    expect(sequence.values, everyElement(RememberCoverMode.none));
  });

  test('a one-sided pattern only receives the matching left cover', () {
    final sections = [
      for (var index = 0; index < 18; index++)
        _section(index, const [0, 0.5, 1]),
    ];
    final sequence = buildRememberCoverSequence(
      _chart(sections),
      random: math.Random(7),
    );
    final covered = sequence.values.where(
      (mode) => mode != RememberCoverMode.none,
    );

    expect(covered, isNotEmpty);
    expect(covered, everyElement(RememberCoverMode.left));
  });

  test('a one-sided pattern only receives the matching right cover', () {
    final sections = [
      for (var index = 0; index < 18; index++)
        _section(index, const [2, 2.5, 3]),
    ];
    final sequence = buildRememberCoverSequence(
      _chart(sections),
      random: math.Random(7),
    );
    final covered = sequence.values.where(
      (mode) => mode != RememberCoverMode.none,
    );

    expect(covered, isNotEmpty);
    expect(covered, everyElement(RememberCoverMode.right));
  });
}

RhythmSection _section(int index, List<double> offsets) {
  final startBeat = index * 8.0;
  return RhythmSection(
    index: index,
    startBeat: startBeat,
    patternLength: 4,
    hairs: [
      for (var localIndex = 0; localIndex < offsets.length; localIndex++)
        HairCue(
          id: index * 100 + localIndex,
          sectionIndex: index,
          localIndex: localIndex,
          growBeat: startBeat + offsets[localIndex],
          targetBeat: startBeat + offsets[localIndex] + 4,
          track: 0,
        ),
    ],
  );
}

RhythmChart _chart(List<RhythmSection> sections) => RhythmChart(
  title: 'Remember',
  timeline: BeatTimeline(const [TempoPoint(beat: 0, bpm: 120)]),
  sections: sections,
  endBeat: sections.last.endBeat,
);
