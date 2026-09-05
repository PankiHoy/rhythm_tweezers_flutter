import 'package:flutter_test/flutter_test.dart';
import 'package:rhythm_tweezers/src/features/gameplay/domain/game_session.dart';
import 'package:rhythm_tweezers/src/features/levels/domain/rhythm_chart.dart';

void main() {
  late RhythmChart chart;

  setUp(() {
    final timeline = BeatTimeline(const [TempoPoint(beat: 0, bpm: 120)]);
    const cue = HairCue(
      id: 0,
      sectionIndex: 0,
      localIndex: 0,
      growBeat: 4,
      targetBeat: 8,
      track: 1,
    );
    chart = RhythmChart(
      title: 'Test',
      timeline: timeline,
      sections: [
        RhythmSection(index: 0, startBeat: 4, patternLength: 4, hairs: [cue]),
      ],
      endBeat: 16,
    );
  });

  test('beat timeline supports tempo changes in both directions', () {
    final timeline = BeatTimeline(const [
      TempoPoint(beat: 0, bpm: 120),
      TempoPoint(beat: 4, bpm: 60),
    ]);

    expect(timeline.durationAtBeat(6), const Duration(seconds: 4));
    expect(timeline.beatAt(const Duration(seconds: 4)), closeTo(6, 0.000001));
    expect(chart.sections.single.completionCueBeat, 11.35);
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

  test('tap inside perfect window removes the exact cue', () {
    final session = GameSession(chart);
    final judgement = session.registerTap(
      chart.timeline.durationAtBeat(8) + const Duration(milliseconds: 44),
    );

    expect(judgement.grade, TimingGrade.perfect);
    expect(judgement.matched, isTrue);
    expect(session.perfectCount, 1);
    expect(session.score, 1);
    expect(session.isSectionPerfect(chart.sections.single), isTrue);
    expect(session.windows.perfect, const Duration(milliseconds: 45));
    expect(session.windows.near, const Duration(milliseconds: 135));
  });

  test(
    'perfect window is strict while the wider near window remains playable',
    () {
      final session = GameSession(chart);
      final judgement = session.registerTap(
        chart.timeline.durationAtBeat(8) + const Duration(milliseconds: 46),
      );

      expect(judgement.grade, TimingGrade.near);
      expect(judgement.matched, isTrue);
    },
  );

  test('a completely unmatched tap does not resolve the hair', () {
    final session = GameSession(chart);
    final judgement = session.registerTap(
      chart.timeline.durationAtBeat(8) - const Duration(milliseconds: 200),
    );
    final runtime = session.runtimeFor(chart.hairs.single);

    expect(judgement.grade, TimingGrade.miss);
    expect(judgement.matched, isFalse);
    expect(session.strayTaps, 1);
    expect(runtime.grade, isNull);
    expect(runtime.judgedAt, isNull);
  });

  test('near hit is partial and an overdue cue expires once', () {
    final nearSession = GameSession(chart);
    final near = nearSession.registerTap(
      chart.timeline.durationAtBeat(8) + const Duration(milliseconds: 90),
    );
    expect(near.grade, TimingGrade.near);
    expect(nearSession.score, 0.5);
    expect(nearSession.isSectionPerfect(chart.sections.single), isFalse);

    final missedSession = GameSession(chart);
    final longHairExpired = missedSession.expireMisses(
      chart.timeline.durationAtBeat(8) + const Duration(milliseconds: 140),
    );
    expect(longHairExpired, isFalse);
    expect(
      missedSession.runtimeFor(chart.hairs.single).grade,
      TimingGrade.miss,
    );
    expect(missedSession.expireMisses(const Duration(seconds: 10)), isFalse);
    expect(missedSession.missCount, 1);
  });

  test('curly hair auto releases after two authored ticks while held', () {
    const longCue = HairCue(
      id: 1,
      sectionIndex: 0,
      localIndex: 0,
      growBeat: 4,
      targetBeat: 8,
      track: 1,
      kind: HairKind.long,
      holdBeats: 0.5,
    );
    final longChart = RhythmChart(
      title: 'Long hair',
      timeline: BeatTimeline(const [TempoPoint(beat: 0, bpm: 120)]),
      sections: [
        RhythmSection(
          index: 0,
          startBeat: 4,
          patternLength: 4,
          hairs: [longCue],
        ),
      ],
      endBeat: 16,
    );
    final session = GameSession(longChart);

    final press = session.registerPress(
      longChart.timeline.durationAtBeat(8) + const Duration(milliseconds: 30),
    );
    expect(press.action, InputAction.holdStart);
    expect(session.activeHold?.cue, same(longCue));

    expect(
      session.completeHoldIfDue(
        longChart.timeline.durationAtBeat(8.5) -
            const Duration(milliseconds: 1),
      ),
      isNull,
    );
    final release = session.completeHoldIfDue(
      longChart.timeline.durationAtBeat(8.5),
    )!;
    expect(release.action, InputAction.holdRelease);
    expect(release.grade, TimingGrade.perfect);
    expect(session.activeHold, isNull);
  });

  test('releasing a curly hair before its release beat is a miss', () {
    const longCue = HairCue(
      id: 1,
      sectionIndex: 0,
      localIndex: 0,
      growBeat: 4,
      targetBeat: 8,
      track: 1,
      kind: HairKind.long,
      holdBeats: 0.5,
    );
    final longChart = RhythmChart(
      title: 'Long hair',
      timeline: BeatTimeline(const [TempoPoint(beat: 0, bpm: 120)]),
      sections: [
        RhythmSection(
          index: 0,
          startBeat: 4,
          patternLength: 4,
          hairs: [longCue],
        ),
      ],
      endBeat: 16,
    );
    final session = GameSession(longChart);
    session.registerPress(longChart.timeline.durationAtBeat(8));

    final release = session.registerRelease(
      longChart.timeline.durationAtBeat(8.125),
    );

    expect(release.grade, TimingGrade.miss);
    expect(session.missCount, 1);
    expect(session.activeHold, isNull);
  });

  test('an overdue curly hair reports that its pull voice must stop', () {
    const longCue = HairCue(
      id: 1,
      sectionIndex: 0,
      localIndex: 0,
      growBeat: 0,
      targetBeat: 4,
      track: 1,
      kind: HairKind.long,
      holdBeats: 0.5,
    );
    final longChart = RhythmChart(
      title: 'Expired long hair',
      timeline: BeatTimeline(const [TempoPoint(beat: 0, bpm: 120)]),
      sections: [
        RhythmSection(
          index: 0,
          startBeat: 0,
          patternLength: 4,
          hairs: const [longCue],
        ),
      ],
      endBeat: 8,
    );
    final session = GameSession(longChart);

    expect(
      session.expireMisses(
        longChart.timeline.durationAtBeat(4) +
            const Duration(milliseconds: 140),
      ),
      isTrue,
    );
    expect(session.runtimeFor(longCue).grade, TimingGrade.miss);
  });
}
