import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rhythm_tweezers/src/core/branding/app_brand.dart';
import 'package:rhythm_tweezers/src/core/branding/default_brand.dart';
import 'package:rhythm_tweezers/src/core/ui/theme/rhythm_theme.dart';
import 'package:rhythm_tweezers/src/features/gameplay/application/gameplay_clock.dart';
import 'package:rhythm_tweezers/src/features/gameplay/application/gameplay_level_preparer.dart';
import 'package:rhythm_tweezers/src/features/gameplay/application/level_outro.dart';
import 'package:rhythm_tweezers/src/features/gameplay/presentation/gameplay_state.dart';
import 'package:rhythm_tweezers/src/features/gameplay/presentation/gameplay_view_model.dart';
import 'package:rhythm_tweezers/src/features/gameplay/presentation/rendering/stage_background_painter.dart';
import 'package:rhythm_tweezers/src/features/gameplay/presentation/widgets/gameplay_overlay.dart';
import 'package:rhythm_tweezers/src/features/gameplay/presentation/widgets/garden_stage.dart';
import 'package:rhythm_tweezers/src/features/levels/domain/level_id.dart';
import 'package:rhythm_tweezers/src/features/levels/domain/rhythm_chart.dart';
import 'package:rhythm_tweezers/src/features/progress/application/level_progress_store.dart';
import 'package:rhythm_tweezers/src/features/settings/domain/gameplay_settings.dart';
import 'package:rhythm_tweezers/src/infrastructure/skins/placeholder_skin.dart';

import '../../../support/chart_fixtures.dart';
import '../../../support/gameplay_fakes.dart';

void main() {
  testWidgets('prepare is idempotent and initializes dependencies once', (
    tester,
  ) async {
    final source = FakeLevelRepository(_chart);
    final audio = FakeRhythmAudioEngine();
    final viewModel = _createViewModel(source.chart, audio, source: source);

    await viewModel.pause();
    final first = viewModel.prepare();
    final second = viewModel.prepare();

    expect(second, same(first));
    await first;
    expect(source.loadCount, 1);
    expect(audio.prepareCount, 1);
    expect(viewModel.phase, GameplayPhase.paused);

    viewModel.dispose();
  });

  testWidgets('typed startup failure can be retried', (tester) async {
    final source = FakeLevelRepository(_chart)..nextError = StateError('bad');
    final viewModel = _createViewModel(
      _chart,
      FakeRhythmAudioEngine(),
      source: source,
    );
    await viewModel.pause();

    await viewModel.prepare();
    expect(viewModel.phase, GameplayPhase.error);
    expect(viewModel.errorMessage, 'Could not load the level');

    await viewModel.retry();
    expect(viewModel.phase, GameplayPhase.paused);
    expect(source.loadCount, 2);
    viewModel.dispose();
  });

  testWidgets('a fresh level starts without READY/GO; retries and resumes '
      'count in on the beat', (tester) async {
    final audio = FakeRhythmAudioEngine();
    final viewModel = _createViewModel(_chart, audio);

    // First run: straight from the title card, behind a short lead only.
    final preparation = viewModel.prepare();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 750));
    await tester.pump(const Duration(milliseconds: 500));
    expect(viewModel.phase, GameplayPhase.ready);
    expect(audio.startCount, 1);
    expect(audio.lastCountIn, isNull);
    expect(audio.lastLead, GameplayViewModel.countInMargin);
    await tester.pump(GameplayViewModel.countInMargin);
    await preparation;
    expect(viewModel.phase, GameplayPhase.playing);
    expect(viewModel.countIn, isNull);

    // Retry. 120 BPM: one beat is 500 ms, so READY sounds 1 s and GO 0.5 s
    // before the song starts, behind a 1.12 s lead.
    final retry = viewModel.replay();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(viewModel.phase, GameplayPhase.ready);
    expect(audio.startCount, 2);
    expect(audio.lastLead, const Duration(milliseconds: 1120));
    expect(audio.lastCountIn?.readyBeforeStart, const Duration(seconds: 1));
    expect(audio.lastCountIn?.goBeforeStart, const Duration(milliseconds: 500));
    await tester.pump(const Duration(milliseconds: 120));
    expect(viewModel.countIn, CountInCue.ready);
    await tester.pump(const Duration(milliseconds: 500));
    expect(viewModel.countIn, CountInCue.go);
    await tester.pump(const Duration(milliseconds: 500));
    await retry;
    expect(viewModel.phase, GameplayPhase.playing);
    expect(viewModel.countIn, isNull);

    audio.position = const Duration(seconds: 2);
    await viewModel.pause();
    expect(viewModel.phase, GameplayPhase.paused);
    expect(audio.pauseCount, 1);

    final resumption = viewModel.resume();
    expect(viewModel.phase, GameplayPhase.ready);
    await tester.pump(const Duration(milliseconds: 120));
    expect(viewModel.countIn, CountInCue.ready);
    await tester.pump(const Duration(milliseconds: 500));
    expect(viewModel.countIn, CountInCue.go);
    await tester.pump(const Duration(milliseconds: 500));
    await resumption;
    expect(viewModel.phase, GameplayPhase.playing);
    expect(viewModel.countIn, isNull);
    expect(audio.resumeCount, 1);

    viewModel.dispose();
  });

  testWidgets('an audio focus interruption enters manual pause', (
    tester,
  ) async {
    final audio = FakeRhythmAudioEngine();
    final viewModel = _createViewModel(_chart, audio);

    final preparation = viewModel.prepare();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 750));
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pump(const Duration(milliseconds: 1120));
    await preparation;

    audio.interrupt();
    await tester.pump();
    expect(viewModel.phase, GameplayPhase.paused);
    expect(audio.pauseCount, 1);

    viewModel.dispose();
  });

  testWidgets('last plucked hair starts the smile and a half-beat body jerk', (
    tester,
  ) async {
    final audio = FakeRhythmAudioEngine();
    final viewModel = _createViewModel(_chart, audio);

    final preparation = viewModel.prepare();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 750));
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pump(const Duration(milliseconds: 1120));
    await preparation;

    viewModel.stage.moveToBeat(7);
    expect(viewModel.stage.sectionSlideProgress, 0);
    expect(viewModel.stage.vegetableSkinForSection(0), 0);
    expect(viewModel.stage.vegetableSkinForSection(1), 1);
    expect(viewModel.stage.vegetableSkinForSection(2), 2);
    expect(viewModel.stage.vegetableSkinForSection(3), 0);
    viewModel.stage.moveToBeat(7.5);
    expect(viewModel.stage.sectionSlideProgress, 0.5);
    viewModel.stage.moveToBeat(8);
    expect(viewModel.stage.workspaceSection?.index, 1);
    expect(viewModel.stage.sectionSlideProgress, 0);

    viewModel.stage.moveToBeat(7.5);
    expect(viewModel.stage.sectionSmileProgress, 0);

    audio.position = _chart.timeline.durationAtBeat(4);
    viewModel.press();
    expect(viewModel.stage.sectionSmileProgress, 0);

    viewModel.stage.moveToBeat(4.125);
    expect(viewModel.stage.sectionSmileProgress, closeTo(0.5, 0.000001));
    expect(viewModel.stage.onionLift, greaterThan(0));

    viewModel.stage.moveToBeat(4.5);
    expect(viewModel.stage.sectionSmileProgress, 1);
    expect(viewModel.stage.onionLift, 0);

    viewModel.stage.moveToBeat(8);
    expect(viewModel.stage.sectionSmileProgress, 0);

    viewModel.dispose();
  });

  testWidgets('every tap snaps the tweezers, even with no hair to pluck', (
    tester,
  ) async {
    final audio = FakeRhythmAudioEngine();
    final viewModel = _createViewModel(_chart, audio)
      ..initializeForTesting(_chart, beat: 1);

    // Nothing is due on beat 1: the tap misses every hair.
    audio.position = _chart.timeline.durationAtBeat(1);
    viewModel.press();
    viewModel.stage.moveToBeat(1.06);

    expect(viewModel.stage.pincerClosed, isTrue);
    expect(viewModel.stage.pincerLunge, greaterThan(0.9));
    expect(audio.perfectPluckTones, isEmpty);
    expect(audio.nearPlucks, 0);

    viewModel.dispose();
  });

  testWidgets('a tap outside play does not snap the tweezers', (tester) async {
    final audio = FakeRhythmAudioEngine();
    final viewModel = _createViewModel(_chart, audio)
      ..initializeForTesting(_chart, phase: GameplayPhase.paused, beat: 1);

    audio.position = _chart.timeline.durationAtBeat(1);
    viewModel.press();
    viewModel.stage.moveToBeat(1.06);

    expect(viewModel.stage.pincerClosed, isFalse);
    expect(viewModel.stage.pincerLunge, 0);
    viewModel.dispose();
  });

  testWidgets('sprite stage decodes and paints the supplied atlases', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(1280, 720));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final viewModel = _createViewModel(_chart, FakeRhythmAudioEngine())
      ..initializeForTesting(_chart, beat: 4);

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: GardenStage(
            scene: viewModel.stage,
            repaint: viewModel.frameRepaint,
            sprites: placeholderSkin.stage,
          ),
        ),
      ),
    );
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 500)),
    );
    await tester.pump();

    expect(find.byType(GardenStage), findsOneWidget);
    // The static background and the per-frame canvas repaint separately.
    expect(
      find.descendant(
        of: find.byType(GardenStage),
        matching: find.byType(RepaintBoundary),
      ),
      findsNWidgets(2),
    );
    expect(
      find.byWidgetPredicate(
        (widget) =>
            widget is CustomPaint && widget.painter is StageBackgroundPainter,
      ),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);

    viewModel.dispose();
  });

  test('eye growth accumulates per plucked hair and resets by section', () {
    final hairs = [
      for (var index = 0; index < 3; index++)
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
      title: 'Eye growth',
      timeline: BeatTimeline(const [TempoPoint(beat: 0, bpm: 120)]),
      sections: [
        RhythmSection(index: 0, startBeat: 0, patternLength: 4, hairs: hairs),
        RhythmSection(index: 1, startBeat: 8, patternLength: 4, hairs: []),
      ],
      endBeat: 16,
      tickBeats: 0.25,
    );
    final audio = FakeRhythmAudioEngine();
    final viewModel = _createViewModel(chart, audio)
      ..initializeForTesting(chart);

    for (var index = 0; index < hairs.length; index++) {
      audio.position = chart.timeline.durationAtBeat(hairs[index].targetBeat);
      viewModel.press();
      expect(viewModel.stage.visibleSectionPluckCount, index + 1);
    }
    viewModel.stage.moveToBeat(8);
    expect(viewModel.stage.visibleSectionPluckCount, 0);
    viewModel.dispose();
  });

  test(
    'pluck effect captures the hit position instead of following motion',
    () {
      final audio = FakeRhythmAudioEngine();
      final viewModel = _createViewModel(_chart, audio)
        ..initializeForTesting(_chart);

      audio.position = _chart.timeline.durationAtBeat(4);
      viewModel.press();
      final effect = viewModel.stage.pluckEffectEvent;

      expect(effect, isNotNull);
      expect(effect!.cue.id, 0);
      expect(effect.jawBeat, 4);
      expect(effect.pullProgress, 0);

      viewModel.stage.moveToBeat(5);
      expect(viewModel.stage.pluckEffectEvent, same(effect));
      expect(viewModel.stage.pluckEffectEvent!.jawBeat, 4);
      viewModel.dispose();
    },
  );

  test('curly pluck effect triggers only when the hold completes', () {
    final chart = RhythmChart(
      title: 'Curly effect',
      timeline: BeatTimeline(const [TempoPoint(beat: 0, bpm: 120)]),
      sections: [
        RhythmSection(
          index: 0,
          startBeat: 0,
          patternLength: 4,
          hairs: [
            HairCue(
              id: 0,
              sectionIndex: 0,
              localIndex: 0,
              growBeat: 0,
              targetBeat: 4,
              track: 0,
              kind: HairKind.long,
              holdBeats: 0.5,
            ),
          ],
        ),
      ],
      endBeat: 8,
      tickBeats: 0.25,
    );
    final audio = FakeRhythmAudioEngine();
    final viewModel = _createViewModel(chart, audio)
      ..initializeForTesting(chart);

    audio.position = chart.timeline.durationAtBeat(4);
    viewModel.press();

    expect(viewModel.stage.session!.activeHold, isNotNull);
    expect(viewModel.stage.pluckEffectEvent, isNull);

    audio.position = chart.timeline.durationAtBeat(4.5);
    for (var frame = 0; frame < 8; frame++) {
      viewModel.onFrame();
    }

    expect(viewModel.stage.session!.activeHold, isNull);
    expect(viewModel.stage.pluckEffectEvent, isNotNull);
    expect(viewModel.stage.pluckEffectEvent!.cue.id, 0);
    expect(viewModel.stage.pluckEffectEvent!.pullProgress, 1);
    viewModel.dispose();
  });

  test('input calibration shifts judgement without shifting rendering', () {
    final audio = FakeRhythmAudioEngine();
    final viewModel = _createViewModel(_chart, audio)
      ..initializeForTesting(
        _chart,
        beat: 3.88,
        settings: const GameplaySettings(
          inputOffset: Duration(milliseconds: 60),
        ),
      );

    audio.position = const Duration(milliseconds: 1940);
    viewModel.press();

    expect(viewModel.stage.beat, closeTo(3.88, 0.000001));
    expect(viewModel.stage.session!.perfectCount, 1);
    expect(
      viewModel.stage.session!.runtimeFor(_chart.hairs.first).judgedAt,
      const Duration(milliseconds: 1940),
    );
    viewModel.dispose();
  });

  test('frame updates do not notify coarse UI listeners', () {
    final viewModel = _createViewModel(_chart, FakeRhythmAudioEngine())
      ..initializeForTesting(_chart);
    var uiNotifications = 0;
    var frameNotifications = 0;
    viewModel.uiState.addListener(() => uiNotifications++);
    viewModel.frameRepaint.addListener(() => frameNotifications++);

    viewModel.onFrame();

    expect(uiNotifications, 0);
    expect(frameNotifications, 1);
    viewModel.dispose();
  });

  test('frame loop samples native audio only on correction frames', () {
    final audio = FakeRhythmAudioEngine();
    final viewModel = _createViewModel(_chart, audio)
      ..initializeForTesting(_chart);
    audio.resetPositionReadCount();

    for (var frame = 0; frame < 7; frame++) {
      viewModel.onFrame();
    }
    expect(audio.positionReadCount, 0);

    viewModel.onFrame();
    expect(audio.positionReadCount, 1);
    viewModel.dispose();
  });

  test('one press reads the authoritative audio position once', () {
    final audio = FakeRhythmAudioEngine();
    final viewModel = _createViewModel(_chart, audio)
      ..initializeForTesting(_chart);
    audio
      ..position = _chart.timeline.durationAtBeat(4)
      ..resetPositionReadCount();

    viewModel.press();

    expect(audio.positionReadCount, 1);
    expect(viewModel.stage.session!.perfectCount, 1);
    viewModel.dispose();
  });

  testWidgets('pause button pauses a running level', (tester) async {
    await tester.binding.setSurfaceSize(const Size(874, 402));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final viewModel = _createViewModel(_chart, FakeRhythmAudioEngine())
      ..initializeForTesting(_chart);
    await tester.pumpWidget(
      MaterialApp(
        theme: buildRhythmTheme(),
        home: BrandScope(
          brand: defaultBrand,
          child: Scaffold(
            body: GameplayOverlay(
              viewModel: viewModel,
              onReplay: () {},
              onExit: () {},
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.bySemanticsLabel('Paused'));
    await tester.pump();
    expect(viewModel.phase, GameplayPhase.paused);
    viewModel.dispose();
  });

  testWidgets('the celebration starts after the last vegetable and waits for '
      'the song before the results', (tester) async {
    final clock = ManualClock();
    final audio = FakeRhythmAudioEngine();
    final viewModel = _createViewModel(
      _chartWithOutro,
      audio,
      clock: GameplayClock(clock: clock),
    );

    final preparation = viewModel.prepare();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 750));
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pump(const Duration(milliseconds: 1120));
    await preparation;
    expect(viewModel.phase, GameplayPhase.playing);

    // Last section ends on beat 32; the chart itself runs to beat 40.
    clock.elapsed = _chartWithOutro.timeline.durationAtBeat(32);
    viewModel.onFrame();
    expect(viewModel.phase, GameplayPhase.playing);

    clock.elapsed += const Duration(milliseconds: 136);
    viewModel.onFrame();
    expect(viewModel.phase, GameplayPhase.cleared);

    await tester.pump(LevelOutro.celebrationDuration);
    expect(viewModel.phase, GameplayPhase.cleared, reason: 'outro still plays');

    audio.completeSong();
    await tester.pump();
    expect(viewModel.phase, GameplayPhase.results);
    viewModel.dispose();
  });

  testWidgets('results never wait past the chart end for a silent outro', (
    tester,
  ) async {
    final clock = ManualClock();
    final viewModel = _createViewModel(
      _chartWithOutro,
      FakeRhythmAudioEngine(),
      clock: GameplayClock(clock: clock),
    )..initializeForTesting(_chartWithOutro);

    clock.elapsed = _chartWithOutro.timeline.durationAtBeat(33);
    viewModel.onFrame();
    expect(viewModel.phase, GameplayPhase.cleared);

    // Seven beats of outro at 120 BPM.
    await tester.pump(const Duration(milliseconds: 3400));
    expect(viewModel.phase, GameplayPhase.cleared);
    await tester.pump(const Duration(milliseconds: 200));
    expect(viewModel.phase, GameplayPhase.results);
    viewModel.dispose();
  });

  testWidgets('pause offers retry and a way back to the levels', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(874, 402));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final viewModel = _createViewModel(_chart, FakeRhythmAudioEngine())
      ..initializeForTesting(_chart, phase: GameplayPhase.paused);
    var exits = 0;
    await tester.pumpWidget(
      MaterialApp(
        theme: buildRhythmTheme(),
        home: BrandScope(
          brand: defaultBrand,
          child: Scaffold(
            body: GameplayOverlay(
              viewModel: viewModel,
              onReplay: () => unawaited(viewModel.replay()),
              onExit: () => exits++,
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.bySemanticsLabel('Levels'));
    expect(exits, 1);

    await tester.tap(find.bySemanticsLabel('Try again'));
    await tester.pump();
    expect(viewModel.phase, GameplayPhase.reveal);
    await tester.pump(const Duration(seconds: 2));
    viewModel.dispose();
  });

  test('vegetable counter publishes once per section, never per frame', () {
    final clock = ManualClock();
    final viewModel = _createViewModel(
      _chart,
      FakeRhythmAudioEngine(),
      clock: GameplayClock(clock: clock),
    )..initializeForTesting(_chart);
    expect(viewModel.hud.value, const GameplayHudState(remaining: 4, total: 4));

    var notifications = 0;
    viewModel.hud.addListener(() => notifications++);
    for (final beat in [1.0, 2.0, 3.5, 7.9]) {
      clock.elapsed = _chart.timeline.durationAtBeat(beat);
      viewModel.onFrame();
    }
    expect(notifications, 0);

    clock.elapsed = _chart.timeline.durationAtBeat(8.1);
    viewModel.onFrame();
    clock.elapsed = _chart.timeline.durationAtBeat(9);
    viewModel.onFrame();
    expect(notifications, 1);
    expect(viewModel.hud.value.remaining, 3);

    clock.elapsed = _chart.timeline.durationAtBeat(25);
    viewModel.onFrame();
    expect(viewModel.hud.value.remaining, 1);
    viewModel.dispose();
  });

  testWidgets('finishing celebrates, then reveals the recorded review', (
    tester,
  ) async {
    final clock = ManualClock();
    final audio = FakeRhythmAudioEngine();
    final recorder = FakeResultRecorder();
    final viewModel = _createViewModel(
      _chart,
      audio,
      clock: GameplayClock(clock: clock),
      recorder: recorder,
    )..initializeForTesting(_chart);

    audio.position = _chart.timeline.durationAtBeat(4);
    viewModel.press();
    clock.elapsed = _chart.timeline.durationAtBeat(_chart.endBeat);
    viewModel
      ..onFrame()
      ..onFrame();

    expect(viewModel.phase, GameplayPhase.cleared);
    expect(audio.celebrations, 1);
    expect(viewModel.review?.result.score, 100);
    expect(viewModel.review?.result.isPerfect, isTrue);
    expect(recorder.calls, hasLength(1));
    expect(recorder.calls.single.$1, LevelId('test:level'));
    expect(viewModel.recordedResult, same(recorder.lastResult));

    await tester.pump(LevelOutro.celebrationDuration);
    expect(viewModel.phase, GameplayPhase.results);
    expect(recorder.calls, hasLength(1));
    viewModel.dispose();
  });

  test('a perfect pluck plays its tone, a near pluck the dull one', () {
    final chart = chartWithSections([
      [0, 0.25, 2],
    ]);
    final audio = FakeRhythmAudioEngine();
    final viewModel = _createViewModel(chart, audio)
      ..initializeForTesting(chart);

    for (final beat in [4.0, 4.25]) {
      audio.position = chart.timeline.durationAtBeat(beat);
      viewModel.press();
    }
    audio.position =
        chart.timeline.durationAtBeat(6) + const Duration(milliseconds: 90);
    viewModel.press();

    expect(audio.perfectPluckTones, [0, 1]);
    expect(audio.nearPlucks, 1);
    expect(viewModel.stage.session!.strayTaps, 0);
    viewModel.dispose();
  });

  test('a stray tap makes no sound and no reaction', () {
    final audio = FakeRhythmAudioEngine();
    final viewModel = _createViewModel(_chart, audio)
      ..initializeForTesting(_chart);
    var frames = 0;
    viewModel.frameRepaint.addListener(() => frames++);

    audio.position = _chart.timeline.durationAtBeat(2);
    viewModel.press();

    expect(audio.perfectPluckTones, isEmpty);
    expect(audio.nearPlucks, 0);
    expect(viewModel.stage.pluckEffectEvent, isNull);
    expect(viewModel.stage.session!.strayTaps, 1);
    expect(frames, 0);
    viewModel.dispose();
  });

  test('letting go of a curly hair early is a miss and stops the pull', () {
    final chart = curlyHairChart();
    final audio = FakeRhythmAudioEngine();
    final viewModel = _createViewModel(chart, audio)
      ..initializeForTesting(chart);

    audio.position = chart.timeline.durationAtBeat(4);
    viewModel.press();
    expect(audio.longPullReleases, [chart.timeline.durationAtBeat(4.5)]);

    audio.position = chart.timeline.durationAtBeat(4.2);
    viewModel.release();

    final session = viewModel.stage.session!;
    expect(session.activeHold, isNull);
    expect(session.missCount, 1);
    expect(audio.longPullStops, 1);
    expect(viewModel.stage.pluckEffectEvent, isNull);

    // A second release has nothing to let go of.
    viewModel.release();
    expect(audio.longPullStops, 1);
    viewModel.dispose();
  });

  test('pausing in the middle of a hold drops the hair', () async {
    final chart = curlyHairChart();
    final audio = FakeRhythmAudioEngine();
    final viewModel = _createViewModel(chart, audio)
      ..initializeForTesting(chart);

    audio.position = chart.timeline.durationAtBeat(4);
    viewModel.press();
    await viewModel.pause();

    final session = viewModel.stage.session!;
    expect(viewModel.phase, GameplayPhase.paused);
    expect(session.activeHold, isNull);
    expect(session.missCount, 1);
    expect(audio.longPullStops, 1);
    viewModel.dispose();
  });

  test('input and frames are ignored while the level is not playing', () {
    final audio = FakeRhythmAudioEngine();
    final viewModel = _createViewModel(_chart, audio)
      ..initializeForTesting(_chart, phase: GameplayPhase.paused);
    audio
      ..position = _chart.timeline.durationAtBeat(4)
      ..resetPositionReadCount();

    viewModel
      ..press()
      ..release()
      ..onFrame();

    expect(audio.positionReadCount, 0);
    expect(viewModel.stage.session!.perfectCount, 0);
    expect(viewModel.stage.beat, 0);
    viewModel.dispose();
  });

  testWidgets('a retry starts from a clean run', (tester) async {
    final clock = ManualClock();
    final audio = FakeRhythmAudioEngine();
    final viewModel = _createViewModel(
      _chart,
      audio,
      clock: GameplayClock(clock: clock),
      recorder: FakeResultRecorder(),
    )..initializeForTesting(_chart);

    audio.position = _chart.timeline.durationAtBeat(4);
    viewModel.press();
    clock.elapsed = _chart.timeline.durationAtBeat(_chart.endBeat);
    viewModel.onFrame();
    expect(viewModel.phase, GameplayPhase.cleared);
    expect(viewModel.review, isNotNull);

    final retry = viewModel.replay();
    await tester.pump();
    expect(viewModel.phase, GameplayPhase.reveal);
    expect(viewModel.review, isNull);
    expect(viewModel.recordedResult, isNull);
    expect(viewModel.stage.session!.perfectCount, 0);
    expect(viewModel.stage.pluckEffectEvent, isNull);
    expect(viewModel.hud.value.remaining, 4);
    expect(audio.stopCount, 1);

    await tester.pump(const Duration(seconds: 3));
    await retry;
    expect(viewModel.phase, GameplayPhase.playing);
    // The abandoned celebration never reveals stale results.
    await tester.pump(LevelOutro.celebrationDuration);
    expect(viewModel.phase, GameplayPhase.playing);
    viewModel.dispose();
  });

  testWidgets('an audio failure is reported, logged, and can be retried', (
    tester,
  ) async {
    final audio = FakeRhythmAudioEngine()
      ..prepareError = StateError('no output device');
    final logger = RecordingLogger();
    final viewModel = _createViewModel(_chart, audio, logger: logger);
    await viewModel.pause();

    await viewModel.prepare();
    expect(viewModel.phase, GameplayPhase.error);
    expect(viewModel.errorMessage, 'Could not prepare game audio');
    expect(logger.errors, ['Could not prepare game audio']);

    audio.prepareError = null;
    await viewModel.retry();
    expect(viewModel.phase, GameplayPhase.paused);
    expect(audio.prepareCount, 2);
    viewModel.dispose();
  });

  testWidgets('closing the screen while loading starts nothing', (
    tester,
  ) async {
    final audio = FakeRhythmAudioEngine();
    final viewModel = _createViewModel(_chart, audio);

    final preparation = viewModel.prepare();
    viewModel.dispose();
    await preparation;
    await tester.pump(const Duration(seconds: 3));

    expect(audio.prepareCount, 0);
    expect(audio.startCount, 0);
    expect(audio.disposed, isTrue);
  });

  test('a result that cannot be recorded still ends the level', () {
    final clock = ManualClock();
    final logger = RecordingLogger();
    final viewModel = _createViewModel(
      _chartWithOutro,
      FakeRhythmAudioEngine(),
      clock: GameplayClock(clock: clock),
      recorder: FakeResultRecorder()..error = StateError('disk full'),
      logger: logger,
    )..initializeForTesting(_chartWithOutro);

    clock.elapsed = _chartWithOutro.timeline.durationAtBeat(40);
    viewModel.onFrame();

    expect(viewModel.phase, GameplayPhase.cleared);
    expect(viewModel.review, isNotNull);
    expect(viewModel.recordedResult, isNull);
    expect(logger.errors, ['Could not record the level result.']);
    viewModel.dispose();
  });

  testWidgets('leaving during the celebration cuts the outro short', (
    tester,
  ) async {
    final clock = ManualClock();
    final audio = FakeRhythmAudioEngine();
    final viewModel = _createViewModel(
      _chartWithOutro,
      audio,
      clock: GameplayClock(clock: clock),
    )..initializeForTesting(_chartWithOutro);
    clock.elapsed = _chartWithOutro.timeline.durationAtBeat(33);
    viewModel.onFrame();
    expect(viewModel.phase, GameplayPhase.cleared);

    await viewModel.pause();
    expect(audio.stopCount, 1);
    expect(viewModel.phase, GameplayPhase.cleared);

    // With the song stopped only the minimum celebration time remains.
    await tester.pump(LevelOutro.celebrationDuration);
    expect(viewModel.phase, GameplayPhase.results);
    viewModel.dispose();
  });

  testWidgets('the count-in is worded by the brand', (tester) async {
    await tester.binding.setSurfaceSize(const Size(874, 402));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final audio = FakeRhythmAudioEngine();
    final viewModel = _createViewModel(_chart, audio)
      ..initializeForTesting(_chart, phase: GameplayPhase.paused);
    await tester.pumpWidget(
      MaterialApp(
        theme: buildRhythmTheme(),
        home: BrandScope(
          brand: defaultBrand,
          child: Scaffold(
            body: GameplayOverlay(
              viewModel: viewModel,
              onReplay: () {},
              onExit: () {},
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.bySemanticsLabel('Resume'));
    await tester.pump(const Duration(milliseconds: 120));
    // Outlined text draws its stroke and fill as two text layers.
    expect(find.text(defaultBrand.menu.countInReady), findsWidgets);
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text(defaultBrand.menu.countInReady), findsNothing);
    expect(find.text(defaultBrand.menu.countInGo), findsWidgets);
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pump();
    expect(viewModel.phase, GameplayPhase.playing);
    expect(find.text(defaultBrand.menu.countInGo), findsNothing);
    viewModel.dispose();
  });
}

final _chartWithOutro = RhythmChart(
  title: 'Outro',
  timeline: BeatTimeline(const [TempoPoint(beat: 0, bpm: 120)]),
  sections: [
    for (var index = 0; index < 4; index++)
      RhythmSection(
        index: index,
        startBeat: index * 8.0,
        patternLength: 4,
        hairs: const [],
      ),
  ],
  endBeat: 40,
  tickBeats: 0.25,
);

final _chart = RhythmChart(
  title: 'Test',
  timeline: BeatTimeline(const [TempoPoint(beat: 0, bpm: 120)]),
  sections: [
    RhythmSection(
      index: 0,
      startBeat: 0,
      patternLength: 4,
      hairs: [
        HairCue(
          id: 0,
          sectionIndex: 0,
          localIndex: 0,
          growBeat: 0,
          targetBeat: 4,
          track: 0,
        ),
      ],
    ),
    RhythmSection(index: 1, startBeat: 8, patternLength: 4, hairs: []),
    RhythmSection(index: 2, startBeat: 16, patternLength: 4, hairs: []),
    RhythmSection(index: 3, startBeat: 24, patternLength: 4, hairs: []),
  ],
  endBeat: 32,
  tickBeats: 0.25,
);

GameplayViewModel _createViewModel(
  RhythmChart chart,
  FakeRhythmAudioEngine audio, {
  FakeLevelRepository? source,
  GameplaySettings settings = const GameplaySettings(),
  GameplayClock? clock,
  LevelResultRecorder? recorder,
  RecordingLogger? logger,
}) => GameplayViewModel(
  levelId: LevelId('test:level'),
  clock: clock,
  outro: LevelOutro(
    levelId: LevelId('test:level'),
    audio: audio,
    resultRecorder: recorder,
    logger: logger ?? RecordingLogger(),
  ),
  preparer: GameplayLevelPreparer(
    levelRepository: source ?? FakeLevelRepository(chart),
    audio: audio,
    settingsRepository: FakeSettingsRepository(settings),
    logger: logger ?? RecordingLogger(),
  ),
  audio: audio,
  logger: logger ?? RecordingLogger(),
);
