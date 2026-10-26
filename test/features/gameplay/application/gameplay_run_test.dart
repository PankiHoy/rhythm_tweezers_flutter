import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:rhythm_tweezers/src/features/gameplay/application/gameplay_run.dart';
import 'package:rhythm_tweezers/src/features/gameplay/domain/game_session.dart';
import 'package:rhythm_tweezers/src/features/gameplay/domain/mode_rules.dart';
import 'package:rhythm_tweezers/src/features/gameplay/domain/remember_cover_sequence.dart';

import '../../../support/chart_fixtures.dart';

void main() {
  test('a run ends one near window after the last thing to play', () {
    // Two sections end on beat 16 (8 s); the chart itself runs to beat 24.
    final chart = chartWithSections([
      [0],
      [0],
    ], endBeat: 24);
    final run = GameplayRun(chart, random: math.Random(1));
    const lastJudgement = Duration(milliseconds: 8135);

    expect(run.performanceEnd, lastJudgement);
    expect(run.isOverAt(const Duration(milliseconds: 8134), 16.2), isFalse);
    expect(run.isOverAt(lastJudgement, 16.27), isTrue);
  });

  test('a run is also over once the chart end beat is reached', () {
    final chart = chartWithSections([
      [0],
    ]);
    final run = GameplayRun(chart, random: math.Random(1));

    expect(run.isOverAt(Duration.zero, chart.endBeat), isTrue);
  });

  test('consecutive ticks climb the tone ladder', () {
    final chart = chartWithSections([
      [0, 0.25, 0.5, 2],
    ]);
    final run = GameplayRun(chart, random: math.Random(1));

    expect(chart.hairs.map(run.toneFor), [0, 1, 2, 0]);
  });

  test('finishing judges untouched hairs as misses', () {
    final chart = chartWithSections([
      [0, 1],
    ]);
    final run = GameplayRun(chart, random: math.Random(1));
    run.session.registerPress(chart.timeline.durationAtBeat(4));

    final review = run.finish(chart.duration);

    expect(review.perfectCount, 1);
    expect(review.missCount, 1);
    expect(review.result.score, 50);
    expect(run.session.runtimeFor(chart.hairs.last).grade, TimingGrade.miss);
  });

  test('remember covers are fixed for the run and feed the review', () {
    // Dense sections so both halves are coverable.
    final chart = chartWithSections([
      for (var index = 0; index < 12; index++) [0, 0.5, 1, 2, 2.5, 3],
    ]);
    final run = GameplayRun(
      chart,
      random: math.Random(7),
      rules: ModeRules.hard,
    );
    final covered = [
      for (final MapEntry(:key, :value) in run.coverModes.entries)
        if (value != RememberCoverMode.none) key,
    ];
    expect(covered, isNotEmpty);

    // Perfect everywhere except the covered sections.
    for (final cue in chart.hairs) {
      if (covered.contains(cue.sectionIndex)) continue;
      run.session.registerPress(chart.timeline.durationAtBeat(cue.targetBeat));
    }
    final review = run.finish(chart.duration);

    expect(review.remarks.map((remark) => remark.name), contains('memoryWeak'));
  });

  test('every run starts from untouched judgement state', () {
    final chart = chartWithSections([
      [0],
    ]);
    final first = GameplayRun(chart, random: math.Random(1));
    first.session.registerPress(chart.timeline.durationAtBeat(4));

    final second = GameplayRun(chart, random: math.Random(1));

    expect(first.session.perfectCount, 1);
    expect(second.session.perfectCount, 0);
    expect(second.session.runtimeFor(chart.hairs.single).grade, isNull);
  });

  test('Normal never covers the beard', () {
    final chart = chartWithSections([
      for (var index = 0; index < 12; index++) [0, 0.5, 1, 2, 2.5, 3],
    ]);
    final run = GameplayRun(chart, random: math.Random(7));

    expect(run.coverModes, isEmpty);
    final review = run.finish(chart.duration);
    expect(
      review.remarks.map((remark) => remark.name),
      isNot(anyOf(contains('memoryWeak'), contains('memoryStrong'))),
    );
  });

  test('Hard judges with tighter windows', () {
    final chart = chartWithSections([
      [0],
      [0],
    ]);
    // 40 ms late: perfect on Normal, only near on Hard.
    final late =
        chart.timeline.durationAtBeat(chart.hairs.first.targetBeat) +
        const Duration(milliseconds: 40);
    // 120 ms late: near on Normal, a miss on Hard.
    final later =
        chart.timeline.durationAtBeat(chart.hairs.last.targetBeat) +
        const Duration(milliseconds: 120);

    final normal = GameplayRun(chart, random: math.Random(1));
    final hard = GameplayRun(
      chart,
      random: math.Random(1),
      rules: ModeRules.hard,
    );
    for (final run in [normal, hard]) {
      run.session
        ..registerPress(late)
        ..registerPress(later)
        ..finish(chart.duration);
    }

    expect(
      normal.session.runtimeFor(chart.hairs.first).grade,
      TimingGrade.perfect,
    );
    expect(normal.session.runtimeFor(chart.hairs.last).grade, TimingGrade.near);
    expect(hard.session.runtimeFor(chart.hairs.first).grade, TimingGrade.near);
    expect(hard.session.runtimeFor(chart.hairs.last).grade, TimingGrade.miss);
    expect(hard.performanceEnd, lessThan(normal.performanceEnd));
  });
}
