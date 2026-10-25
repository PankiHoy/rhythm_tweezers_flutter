import 'package:flutter_test/flutter_test.dart';
import 'package:rhythm_tweezers/src/features/levels/domain/rhythm_chart.dart';

import '../../../support/chart_fixtures.dart';

void main() {
  test('beat timeline supports tempo changes in both directions', () {
    final timeline = BeatTimeline(const [
      TempoPoint(beat: 0, bpm: 120),
      TempoPoint(beat: 4, bpm: 60),
    ]);

    expect(timeline.durationAtBeat(6), const Duration(seconds: 4));
    expect(timeline.beatAt(const Duration(seconds: 4)), closeTo(6, 0.000001));
  });

  test('large tempo maps preserve beat/time round trips', () {
    final timeline = BeatTimeline([
      for (var beat = 0; beat < 1000; beat++)
        TempoPoint(beat: beat.toDouble(), bpm: 90 + (beat % 120)),
    ]);

    for (final beat in [0.0, 0.5, 319.75, 777.125, 999.5]) {
      final duration = timeline.durationAtBeat(beat);
      expect(timeline.beatAt(duration), closeTo(beat, 0.00001));
    }
  });

  test('chart and section defensively copy source collections', () {
    final sourceHairs = <HairCue>[
      const HairCue(
        id: 1,
        sectionIndex: 0,
        localIndex: 0,
        growBeat: 0,
        targetBeat: 4,
        track: 1,
      ),
    ];
    final section = RhythmSection(
      index: 0,
      startBeat: 0,
      patternLength: 4,
      hairs: sourceHairs,
    );
    final sourceSections = <RhythmSection>[section];
    final immutableChart = RhythmChart(
      title: 'Immutable',
      timeline: BeatTimeline(const [TempoPoint(beat: 0, bpm: 120)]),
      sections: sourceSections,
      endBeat: 8,
    );

    sourceHairs.clear();
    sourceSections.clear();

    expect(section.hairs, hasLength(1));
    expect(immutableChart.sections, hasLength(1));
    expect(
      () => section.hairs.add(
        const HairCue(
          id: 2,
          sectionIndex: 0,
          localIndex: 1,
          growBeat: 1,
          targetBeat: 5,
          track: 1,
        ),
      ),
      throwsUnsupportedError,
    );
    expect(() => immutableChart.sections.add(section), throwsUnsupportedError);
  });

  test('audio tick uses the fastest tempo so voices can never overlap', () {
    final timeline = BeatTimeline(const [
      TempoPoint(beat: 0, bpm: 120),
      TempoPoint(beat: 16, bpm: 160),
    ]);

    expect(
      timeline.shortestDurationForBeatSpan(0.25),
      const Duration(microseconds: 93750),
    );
  });

  group('BeatTimeline', () {
    test('rejects tempo maps that cannot place every beat', () {
      expect(() => BeatTimeline(const []), throwsArgumentError);
      expect(
        () => BeatTimeline(const [TempoPoint(beat: 0, bpm: 0)]),
        throwsArgumentError,
      );
      expect(
        () => BeatTimeline(const [TempoPoint(beat: 1, bpm: 120)]),
        throwsArgumentError,
      );
      expect(
        () => BeatTimeline(const [
          TempoPoint(beat: 0, bpm: 120),
          TempoPoint(beat: 0, bpm: 90),
        ]),
        throwsArgumentError,
      );
      expect(
        () => BeatTimeline(const [TempoPoint(beat: 0, bpm: double.infinity)]),
        throwsArgumentError,
      );
    });

    test('sorts tempo points and reports the tempo in force', () {
      final timeline = BeatTimeline(const [
        TempoPoint(beat: 8, bpm: 60),
        TempoPoint(beat: 0, bpm: 120),
      ]);

      expect(timeline.points.map((point) => point.beat), [0, 8]);
      expect(timeline.bpmAtBeat(7.99), 120);
      expect(timeline.bpmAtBeat(8), 60);
    });

    test('the audio start offset shifts both conversions equally', () {
      final timeline = BeatTimeline(const [
        TempoPoint(beat: 0, bpm: 120),
      ], audioStartOffset: const Duration(milliseconds: -2100));

      // Beat zero sits 2.1 s before the audio file starts.
      expect(timeline.durationAtBeat(0), const Duration(milliseconds: -2100));
      expect(timeline.beatAt(Duration.zero), closeTo(4.2, 0.000001));
      expect(
        timeline.beatAt(timeline.durationAtBeat(10)),
        closeTo(10, 0.000001),
      );
    });

    test('a beat span must be positive', () {
      final timeline = steadyTimeline();

      expect(
        () => timeline.shortestDurationForBeatSpan(0),
        throwsArgumentError,
      );
      expect(
        () => timeline.shortestDurationForBeatSpan(double.nan),
        throwsArgumentError,
      );
    });
  });

  group('RhythmSection', () {
    test('derives its response window and completion cue', () {
      final section = RhythmSection(
        index: 0,
        startBeat: 4,
        patternLength: 4,
        hairs: [hairCue(id: 0, growBeat: 4)],
      );

      expect(section.responseStartBeat, 8);
      expect(section.endBeat, 12);
      expect(section.completionCueBeat, 11.35);
      expect(section.authoredCompletionCueBeat, isNull);
      expect(section.contains(4), isTrue);
      expect(section.contains(12), isFalse);
    });

    test('an authored completion cue replaces the fallback', () {
      final section = RhythmSection(
        index: 0,
        startBeat: 0,
        patternLength: 4,
        hairs: const [],
        completionCueBeat: 7.5,
      );

      expect(section.completionCueBeat, 7.5);
      expect(
        () => RhythmSection(
          index: 0,
          startBeat: 0,
          patternLength: 4,
          hairs: const [],
          completionCueBeat: 8,
        ),
        throwsArgumentError,
      );
    });

    test('rejects hairs that do not belong to its pattern', () {
      RhythmSection withCue(HairCue cue) =>
          RhythmSection(index: 0, startBeat: 0, patternLength: 4, hairs: [cue]);

      // Grows in the response half.
      expect(() => withCue(hairCue(id: 0, growBeat: 4)), throwsArgumentError);
      // Belongs to another section.
      expect(
        () => withCue(hairCue(id: 0, growBeat: 0, sectionIndex: 1)),
        throwsArgumentError,
      );
      expect(
        () => RhythmSection(
          index: 0,
          startBeat: 0,
          patternLength: 0,
          hairs: const [],
        ),
        throwsArgumentError,
      );
    });

    test('hairs spread across the beard in authoring order', () {
      final section = RhythmSection(
        index: 0,
        startBeat: 0,
        patternLength: 4,
        hairs: [
          hairCue(id: 0, growBeat: 0),
          hairCue(id: 1, growBeat: 1.5, localIndex: 1),
          hairCue(id: 2, growBeat: 3, localIndex: 2),
        ],
      );

      expect(section.hairs.map(section.visualProgressForCue), [0, 0.5, 1]);
      // The pincer reaches each hair exactly on its target beat.
      for (final cue in section.hairs) {
        expect(
          section.visualProgressAtBeat(cue.targetBeat),
          section.visualProgressForCue(cue),
        );
      }
    });
  });

  group('RhythmChart', () {
    test('finds the section playing at a beat and the gaps between', () {
      final chart = RhythmChart(
        title: 'Gaps',
        timeline: steadyTimeline(),
        sections: [
          RhythmSection(index: 0, startBeat: 4, patternLength: 2, hairs: []),
          RhythmSection(index: 1, startBeat: 12, patternLength: 2, hairs: []),
        ],
        endBeat: 20,
      );

      expect(chart.sectionAt(3.99), isNull);
      expect(chart.sectionAt(4)?.index, 0);
      expect(chart.sectionAt(7.99)?.index, 0);
      expect(chart.sectionAt(8), isNull);
      expect(chart.sectionAt(12)?.index, 1);
      expect(chart.sectionAt(16), isNull);
    });

    test('rejects unordered sections and an end before the last section', () {
      RhythmSection at(int index, double startBeat) => RhythmSection(
        index: index,
        startBeat: startBeat,
        patternLength: 4,
        hairs: const [],
      );

      expect(
        () => RhythmChart(
          title: 'Unordered',
          timeline: steadyTimeline(),
          sections: [at(0, 8), at(1, 0)],
          endBeat: 32,
        ),
        throwsArgumentError,
      );
      expect(
        () => RhythmChart(
          title: 'Short',
          timeline: steadyTimeline(),
          sections: [at(0, 0)],
          endBeat: 7,
        ),
        throwsArgumentError,
      );
      expect(
        () => RhythmChart(
          title: 'No grid',
          timeline: steadyTimeline(),
          sections: [at(0, 0)],
          endBeat: 8,
          tickBeats: 0,
        ),
        throwsArgumentError,
      );
    });

    test('flattens hairs in section order and measures its length', () {
      final chart = chartWithSections([
        [0, 1],
        [],
        [2],
      ]);

      expect(chart.hairs.map((cue) => cue.id), [0, 1, 2]);
      expect(chart.noteCount, 3);
      expect(chart.duration, const Duration(seconds: 12));
      expect(chart.shortestTickDuration, const Duration(milliseconds: 125));
    });
  });
}
