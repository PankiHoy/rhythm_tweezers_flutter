import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:rhythm_tweezers/src/features/gameplay/application/gameplay_run.dart';
import 'package:rhythm_tweezers/src/features/gameplay/domain/mode_rules.dart';
import 'package:rhythm_tweezers/src/features/gameplay/domain/remember_cover_sequence.dart';
import 'package:rhythm_tweezers/src/features/gameplay/presentation/stage/stage_scene.dart';
import 'package:rhythm_tweezers/src/features/levels/domain/rhythm_chart.dart';

import '../../../../support/chart_fixtures.dart';

/// Hard rules, so the Remember covers are part of the scene.
GameplayRun _run(RhythmChart chart, {int seed = 1}) =>
    GameplayRun(chart, random: math.Random(seed), rules: ModeRules.hard);

void main() {
  test('an empty scene shows nothing and ignores the clock', () {
    final scene = StageScene()..moveTo(const Duration(seconds: 3));

    expect(scene.position, Duration.zero);
    expect(scene.beat, 0);
    expect(scene.session, isNull);
    expect(scene.visibleSection, isNull);
    expect(scene.workspaceSection, isNull);
    expect(scene.nextWorkspaceSection, isNull);
    expect(scene.sectionSlideProgress, 0);
    expect(scene.pincerBeat, 0);
    expect(scene.longPullProgress, 0);
    expect(scene.pincerClosed, isFalse);
    expect(scene.onionLift, 0);
    expect(scene.pluckEffectEvent, isNull);
    expect(scene.rememberCoverForSection(0), RememberCoverMode.none);
  });

  test('moving the clock resolves the beat and the sections on stage', () {
    final chart = chartWithSections([
      [0],
      [],
      [],
    ]);
    final scene = StageScene()..begin(_run(chart));

    scene.moveTo(const Duration(seconds: 2));
    expect(scene.beat, closeTo(4, 1e-9));
    expect(scene.visibleSection?.index, 0);
    expect(scene.workspaceSection?.index, 0);
    expect(scene.nextWorkspaceSection?.index, 1);
    expect(scene.workspaceIndex, 0);

    scene.moveToBeat(16);
    expect(scene.position, const Duration(seconds: 8));
    expect(scene.workspaceSection?.index, 2);
    expect(scene.nextWorkspaceSection, isNull);
  });

  test('the next vegetable slides in over the last beat of a section', () {
    final chart = chartWithSections([[], []]);
    final scene = StageScene()..begin(_run(chart));

    scene.moveToBeat(7);
    expect(scene.sectionSlideProgress, 0);
    scene.moveToBeat(7.25);
    expect(scene.sectionSlideProgress, 0.25);
    // The last vegetable has nothing to make room for.
    scene.moveToBeat(15.5);
    expect(scene.sectionSlideProgress, 0);
  });

  test('a short pluck freezes its effect where it happened', () {
    final chart = chartWithSections([
      [0, 1],
    ]);
    final scene = StageScene()..begin(_run(chart));

    scene
      ..moveToBeat(4)
      ..shortHairPlucked(chart.hairs.first);
    final effect = scene.pluckEffectEvent!;
    expect(effect.cue, same(chart.hairs.first));
    expect(effect.jawBeat, 4);
    expect(effect.pullProgress, 0);
    expect(scene.pincerClosed, isTrue);
    expect(scene.visibleSectionPluckCount, 1);
    expect(scene.sectionSmileProgress, 0);

    scene.moveToBeat(4.3);
    expect(scene.pluckEffectEvent, same(effect));
    expect(scene.pincerClosed, isFalse);
    expect(scene.pincerBeat, 4.3);
  });

  test('the last hair of a section starts the smile', () {
    final chart = chartWithSections([
      [0, 1],
    ]);
    final scene = StageScene()..begin(_run(chart));

    scene
      ..moveToBeat(5)
      ..shortHairPlucked(chart.hairs.last)
      ..moveToBeat(5.125);

    expect(scene.sectionSmileProgress, closeTo(0.5, 1e-9));
  });

  test('the pincer waits on a held curly hair and pulls it outwards', () {
    final chart = curlyHairChart();
    final run = _run(chart);
    final scene = StageScene()..begin(run);
    run.session.registerPress(chart.timeline.durationAtBeat(4));

    scene.moveToBeat(4.25);
    expect(scene.pincerBeat, 4);
    expect(scene.longPullProgress, closeTo(0.5, 1e-9));
    expect(scene.pincerClosed, isTrue);

    scene.moveToBeat(4.6);
    expect(scene.longPullProgress, 1);
  });

  test('after a release the pincer eases back onto the clock', () {
    final chart = curlyHairChart();
    final run = _run(chart);
    final scene = StageScene()..begin(run);
    run.session.registerPress(chart.timeline.durationAtBeat(4));
    final release = chart.timeline.durationAtBeat(4.5);

    scene.moveTo(release);
    final completed = run.session.completeHoldIfDue(release)!;
    scene.longHairReleased(completed.cue!);

    final effect = scene.pluckEffectEvent!;
    expect(effect.jawBeat, 4);
    expect(effect.pullProgress, 1);
    expect(scene.pincerBeat, 4);
    expect(scene.longPullProgress, 1);
    expect(scene.sectionSmileProgress, 0);

    scene.moveToBeat(4.625);
    expect(scene.pincerBeat, inExclusiveRange(4, 4.625));
    expect(scene.longPullProgress, closeTo(0.5, 1e-6));
    expect(scene.sectionSmileProgress, closeTo(0.5, 1e-6));

    scene.moveToBeat(4.75);
    expect(scene.pincerBeat, 4.75);
    expect(scene.longPullProgress, 0);
  });

  test('cancelling the catch-up drops the pincer onto the clock', () {
    final chart = curlyHairChart();
    final run = _run(chart);
    final scene = StageScene()..begin(run);
    run.session.registerPress(chart.timeline.durationAtBeat(4));
    final release = chart.timeline.durationAtBeat(4.5);
    scene
      ..moveTo(release)
      ..longHairReleased(run.session.completeHoldIfDue(release)!.cue!)
      ..cancelPincerCatchUp();

    expect(scene.pincerBeat, closeTo(4.5, 1e-9));
    expect(scene.longPullProgress, 0);
  });

  test('a remember cover slides in just before the response window', () {
    final chart = chartWithSections([
      for (var index = 0; index < 12; index++) [0, 0.5, 1, 2, 2.5, 3],
    ]);
    final run = _run(chart, seed: 7);
    final scene = StageScene()..begin(run);
    final covered = chart.sections.firstWhere(
      (section) => run.coverModes[section.index] != RememberCoverMode.none,
    );
    final uncovered = chart.sections.firstWhere(
      (section) => run.coverModes[section.index] == RememberCoverMode.none,
    );

    expect(
      scene.rememberCoverForSection(covered.index),
      isNot(RememberCoverMode.none),
    );
    // Entrance lasts min(1, patternLength / 4) = 1 beat before the response.
    scene.moveToBeat(covered.responseStartBeat - 1);
    expect(scene.rememberCoverProgressFor(covered), 0);
    scene.moveToBeat(covered.responseStartBeat - 0.5);
    expect(scene.rememberCoverProgressFor(covered), 0.5);
    scene.moveToBeat(covered.responseStartBeat + 2);
    expect(scene.rememberCoverProgressFor(covered), 1);
    expect(scene.rememberCoverProgressFor(uncovered), 0);
  });

  test('a new run clears reactions but effect serials keep growing', () {
    final chart = chartWithSections([
      [0],
    ]);
    final scene = StageScene()..begin(_run(chart));
    scene
      ..moveToBeat(4)
      ..shortHairPlucked(chart.hairs.single);
    final firstSerial = scene.pluckEffectEvent!.serial;

    scene.begin(_run(chart));
    expect(scene.beat, 0);
    expect(scene.position, Duration.zero);
    expect(scene.pluckEffectEvent, isNull);
    expect(scene.visibleSectionPluckCount, 0);
    expect(scene.pincerClosed, isFalse);

    scene
      ..moveToBeat(4)
      ..shortHairPlucked(chart.hairs.single);
    // The stage widget tells bursts apart by serial, across retries too.
    expect(scene.pluckEffectEvent!.serial, greaterThan(firstSerial));
  });

  test('a run starts on beat zero even when the audio starts mid-chart', () {
    final chart = chartWithSections(
      [
        [0],
      ],
      timeline: BeatTimeline(const [
        TempoPoint(beat: 0, bpm: 120),
      ], audioStartOffset: const Duration(seconds: -1)),
    );
    final scene = StageScene()..begin(_run(chart));

    expect(scene.beat, 0);
    scene.moveTo(Duration.zero);
    expect(scene.beat, closeTo(2, 1e-9));
  });
}
