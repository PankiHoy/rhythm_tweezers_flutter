import 'package:flutter_test/flutter_test.dart';
import 'package:rhythm_tweezers/src/features/gameplay/domain/game_session.dart';
import 'package:rhythm_tweezers/src/features/gameplay/domain/performance_review.dart';
import 'package:rhythm_tweezers/src/features/levels/domain/rhythm_chart.dart';
import 'package:rhythm_tweezers/src/features/progress/domain/level_result.dart';

void main() {
  late RhythmChart chart;

  setUp(() {
    chart = _chart(shortHairs: 9, curlyHairs: 1);
  });

  test('an all-perfect run scores 100, is perfect, and ends flawless', () {
    final session = GameSession(chart);
    _playAll(session, chart, offset: Duration.zero);

    final review = PerformanceReview.evaluate(chart: chart, session: session);

    expect(review.result.score, 100);
    expect(review.result.isPerfect, isTrue);
    expect(review.result.rank, PerformanceRank.superb);
    expect(review.remarks.last, ReviewRemark.flawless);
    expect(
      review.remarks.length,
      lessThanOrEqualTo(PerformanceReview.maxRemarks),
    );
  });

  test('one near hit floors the score below 100 and breaks the perfect', () {
    final session = GameSession(chart);
    _playAll(session, chart, offset: Duration.zero, nearCueId: 0);

    final review = PerformanceReview.evaluate(chart: chart, session: session);

    expect(review.result.score, 95);
    expect(review.result.isPerfect, isFalse);
    expect(review.nearCount, 1);
    expect(review.remarks, isNot(contains(ReviewRemark.flawless)));
  });

  test('an untouched run is Try Again with a weak remark', () {
    final session = GameSession(chart)..finish(chart.duration);

    final review = PerformanceReview.evaluate(chart: chart, session: session);

    expect(review.result.score, 0);
    expect(review.result.rank, PerformanceRank.tryAgain);
    expect(review.missCount, chart.noteCount);
    expect(review.remarks, contains(ReviewRemark.shortHairsShaky));
    expect(review.remarks, contains(ReviewRemark.curlyHairsWeak));
  });

  test('performance ends after the last section and last release', () {
    final withHold = RhythmChart(
      title: 'Hold',
      timeline: BeatTimeline(const [TempoPoint(beat: 0, bpm: 120)]),
      sections: [
        RhythmSection(
          index: 0,
          startBeat: 0,
          patternLength: 4,
          hairs: const [
            HairCue(
              id: 0,
              sectionIndex: 0,
              localIndex: 0,
              growBeat: 0,
              targetBeat: 7,
              track: 0,
              kind: HairKind.long,
              holdBeats: 2,
            ),
          ],
        ),
      ],
      endBeat: 20,
    );

    expect(chart.performanceEndBeat, 32);
    expect(withHold.performanceEndBeat, 9);
  });

  test('covered sections are judged as memory work', () {
    final session = GameSession(chart)..finish(chart.duration);

    final covered = PerformanceReview.evaluate(
      chart: chart,
      session: session,
      coveredSections: {0},
    );
    final uncovered = PerformanceReview.evaluate(
      chart: chart,
      session: session,
    );

    expect(covered.remarks, contains(ReviewRemark.memoryWeak));
    expect(uncovered.remarks, isNot(contains(ReviewRemark.memoryWeak)));
  });
}

void _playAll(
  GameSession session,
  RhythmChart chart, {
  required Duration offset,
  int? nearCueId,
}) {
  for (final cue in chart.hairs) {
    final target = chart.timeline.durationAtBeat(cue.targetBeat);
    final at = cue.id == nearCueId
        ? target + const Duration(milliseconds: 90)
        : target + offset;
    session.registerPress(at);
    if (cue.isLong) {
      session.completeHoldIfDue(chart.timeline.durationAtBeat(cue.releaseBeat));
    }
  }
  session.finish(chart.duration);
}

RhythmChart _chart({required int shortHairs, required int curlyHairs}) {
  const patternLength = 16.0;
  final hairs = <HairCue>[
    for (var index = 0; index < shortHairs + curlyHairs; index++)
      HairCue(
        id: index,
        sectionIndex: 0,
        localIndex: index,
        growBeat: index.toDouble(),
        targetBeat: patternLength + index,
        track: 0,
        kind: index < shortHairs ? HairKind.short : HairKind.long,
        holdBeats: index < shortHairs ? 0 : 0.5,
      ),
  ];
  return RhythmChart(
    title: 'Review',
    timeline: BeatTimeline(const [TempoPoint(beat: 0, bpm: 120)]),
    sections: [
      RhythmSection(
        index: 0,
        startBeat: 0,
        patternLength: patternLength,
        hairs: hairs,
      ),
    ],
    endBeat: patternLength * 2,
    tickBeats: 0.25,
  );
}
