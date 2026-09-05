import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rhythm_tweezers/src/application/ports/rhythm_chart_source.dart';
import 'package:rhythm_tweezers/src/domain/rhythm/rhythm_chart.dart';
import 'package:rhythm_tweezers/src/presentation/game/game_controller.dart';
import 'package:rhythm_tweezers/src/presentation/game/widgets/garden_stage.dart';
import 'package:rhythm_tweezers/src/services/audio/rhythm_audio_engine.dart';

void main() {
  testWidgets('prepare is idempotent and initializes dependencies once', (
    tester,
  ) async {
    final source = _FakeChartSource(_chart);
    final audio = _FakeAudioEngine();
    final controller = GameController(chartSource: source, audio: audio);

    await controller.pause();
    final first = controller.prepare();
    final second = controller.prepare();

    expect(second, same(first));
    await first;
    expect(source.loadCount, 1);
    expect(audio.prepareCount, 1);
    expect(controller.phase, GamePhase.paused);

    controller.dispose();
  });

  testWidgets('READY and GO finish before the shared audio/chart anchor', (
    tester,
  ) async {
    final audio = _FakeAudioEngine();
    final controller = GameController(
      chartSource: _FakeChartSource(_chart),
      audio: audio,
    );

    final preparation = controller.prepare();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 750));
    await tester.pump(const Duration(milliseconds: 500));
    expect(controller.countIn, 'READY');
    expect(audio.startCount, 0);
    await tester.pump(const Duration(milliseconds: 300));
    expect(controller.countIn, 'GO!');
    expect(audio.startCount, 1);
    await tester.pump(const Duration(milliseconds: 300));
    await preparation;
    expect(controller.phase, GamePhase.playing);
    expect(controller.countIn, isNull);

    audio.position = const Duration(seconds: 2);
    await controller.pause();
    expect(controller.phase, GamePhase.paused);
    expect(audio.pauseCount, 1);

    final resumption = controller.resume();
    expect(controller.phase, GamePhase.ready);
    expect(controller.countIn, 'READY');
    await tester.pump(const Duration(milliseconds: 300));
    expect(controller.countIn, 'GO!');
    await tester.pump(const Duration(milliseconds: 300));
    await resumption;
    expect(controller.phase, GamePhase.playing);
    expect(controller.countIn, isNull);
    expect(audio.resumeCount, 1);

    controller.dispose();
  });

  testWidgets('an audio focus interruption enters manual pause', (
    tester,
  ) async {
    final audio = _FakeAudioEngine();
    final controller = GameController(
      chartSource: _FakeChartSource(_chart),
      audio: audio,
    );

    final preparation = controller.prepare();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 750));
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pump(const Duration(milliseconds: 300));
    await preparation;

    audio.interrupt();
    await tester.pump();
    expect(controller.phase, GamePhase.paused);
    expect(audio.pauseCount, 1);

    controller.dispose();
  });

  testWidgets('last plucked hair starts the smile and a half-beat body jerk', (
    tester,
  ) async {
    final audio = _FakeAudioEngine();
    final controller = GameController(
      chartSource: _FakeChartSource(_chart),
      audio: audio,
    );

    final preparation = controller.prepare();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 750));
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pump(const Duration(milliseconds: 300));
    await preparation;

    controller.setBeatForTesting(7);
    expect(controller.sectionSlideProgress, 0);
    expect(controller.vegetableSkinForSection(0), 0);
    expect(controller.vegetableSkinForSection(1), 1);
    expect(controller.vegetableSkinForSection(2), 2);
    expect(controller.vegetableSkinForSection(3), 0);
    controller.setBeatForTesting(7.5);
    expect(controller.sectionSlideProgress, 0.5);
    controller.setBeatForTesting(8);
    expect(controller.workspaceSection?.index, 1);
    expect(controller.sectionSlideProgress, 0);

    controller.setBeatForTesting(7.5);
    expect(controller.sectionSmileProgress, 0);

    audio.position = _chart.timeline.durationAtBeat(4);
    controller.press();
    expect(controller.sectionSmileProgress, 0);

    controller.setBeatForTesting(4.125);
    expect(controller.sectionSmileProgress, closeTo(0.5, 0.000001));
    expect(controller.onionLift, greaterThan(0));

    controller.setBeatForTesting(4.5);
    expect(controller.sectionSmileProgress, 1);
    expect(controller.onionLift, 0);

    controller.setBeatForTesting(8);
    expect(controller.sectionSmileProgress, 0);

    controller.dispose();
  });

  testWidgets('sprite stage decodes and paints the supplied atlases', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(1280, 720));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final controller = GameController(
      chartSource: _FakeChartSource(_chart),
      audio: _FakeAudioEngine(),
    )..initializeForTesting(_chart, beat: 4);

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(body: GardenStage(controller: controller)),
      ),
    );
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 500)),
    );
    await tester.pump();

    expect(find.byType(GardenStage), findsOneWidget);
    expect(
      find.descendant(
        of: find.byType(GardenStage),
        matching: find.byType(RepaintBoundary),
      ),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);

    controller.dispose();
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
    final audio = _FakeAudioEngine();
    final controller = GameController(
      chartSource: _FakeChartSource(chart),
      audio: audio,
    )..initializeForTesting(chart);

    for (var index = 0; index < hairs.length; index++) {
      audio.position = chart.timeline.durationAtBeat(hairs[index].targetBeat);
      controller.press();
      expect(controller.visibleSectionPluckCount, index + 1);
    }
    controller.setBeatForTesting(8);
    expect(controller.visibleSectionPluckCount, 0);
    controller.dispose();
  });

  test(
    'pluck effect captures the hit position instead of following motion',
    () {
      final audio = _FakeAudioEngine();
      final controller = GameController(
        chartSource: _FakeChartSource(_chart),
        audio: audio,
      )..initializeForTesting(_chart);

      audio.position = _chart.timeline.durationAtBeat(4);
      controller.press();
      final effect = controller.pluckEffectEvent;

      expect(effect, isNotNull);
      expect(effect!.cue.id, 0);
      expect(effect.jawBeat, 4);
      expect(effect.pullProgress, 0);

      controller.setBeatForTesting(5);
      expect(controller.pluckEffectEvent, same(effect));
      expect(controller.pluckEffectEvent!.jawBeat, 4);
      controller.dispose();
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
    final audio = _FakeAudioEngine();
    final controller = GameController(
      chartSource: _FakeChartSource(chart),
      audio: audio,
    )..initializeForTesting(chart);

    audio.position = chart.timeline.durationAtBeat(4);
    controller.press();

    expect(controller.session!.activeHold, isNotNull);
    expect(controller.pluckEffectEvent, isNull);

    audio.position = chart.timeline.durationAtBeat(4.5);
    for (var frame = 0; frame < 8; frame++) {
      controller.onFrame();
    }

    expect(controller.session!.activeHold, isNull);
    expect(controller.pluckEffectEvent, isNotNull);
    expect(controller.pluckEffectEvent!.cue.id, 0);
    expect(controller.pluckEffectEvent!.pullProgress, 1);
    controller.dispose();
  });
}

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

class _FakeChartSource implements RhythmChartSource {
  _FakeChartSource(this.chart);

  final RhythmChart chart;
  int loadCount = 0;

  @override
  Future<RhythmChart> load() async {
    loadCount++;
    return chart;
  }
}

class _FakeAudioEngine implements RhythmAudioEngine {
  final StreamController<RhythmPlaybackState> _processing =
      StreamController.broadcast();
  final StreamController<void> _interruptions = StreamController.broadcast();

  @override
  Duration position = Duration.zero;
  int pauseCount = 0;
  int prepareCount = 0;
  int resumeCount = 0;
  int startCount = 0;

  @override
  Stream<RhythmPlaybackState> get processingStateStream => _processing.stream;

  @override
  Stream<void> get interruptionStream => _interruptions.stream;

  void interrupt() => _interruptions.add(null);

  @override
  Future<void> prepare(RhythmChart chart) async {
    prepareCount++;
  }

  @override
  Future<void> startSong({Duration lead = Duration.zero}) async {
    startCount++;
    await Future<void>.delayed(lead);
    position = Duration.zero;
  }

  @override
  Future<void> pauseSong() async {
    pauseCount++;
  }

  @override
  Future<void> resumeSong({Duration lead = Duration.zero}) async {
    await Future<void>.delayed(lead);
    resumeCount++;
  }

  @override
  Future<void> stopSong() async {
    position = Duration.zero;
  }

  @override
  void startLongPull({required Duration releasePosition}) {}

  @override
  void stopLongPull() {}

  @override
  void playNearPluck() {}

  @override
  void playPerfectPluck({required int toneIndex}) {}

  @override
  Future<void> dispose() async {
    await _processing.close();
    await _interruptions.close();
  }
}
