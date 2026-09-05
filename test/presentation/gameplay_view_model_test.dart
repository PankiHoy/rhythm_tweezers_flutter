import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rhythm_tweezers/src/core/diagnostics/app_logger.dart';
import 'package:rhythm_tweezers/src/features/gameplay/application/ports/rhythm_audio_engine.dart';
import 'package:rhythm_tweezers/src/features/gameplay/presentation/gameplay_state.dart';
import 'package:rhythm_tweezers/src/features/gameplay/presentation/gameplay_view_model.dart';
import 'package:rhythm_tweezers/src/features/gameplay/presentation/widgets/garden_stage.dart';
import 'package:rhythm_tweezers/src/features/levels/application/rhythm_level_repository.dart';
import 'package:rhythm_tweezers/src/features/levels/domain/level_id.dart';
import 'package:rhythm_tweezers/src/features/levels/domain/rhythm_chart.dart';
import 'package:rhythm_tweezers/src/features/levels/domain/rhythm_level.dart';
import 'package:rhythm_tweezers/src/features/settings/application/gameplay_settings_repository.dart';
import 'package:rhythm_tweezers/src/features/settings/domain/gameplay_settings.dart';

void main() {
  testWidgets('prepare is idempotent and initializes dependencies once', (
    tester,
  ) async {
    final source = _FakeLevelRepository(_chart);
    final audio = _FakeAudioEngine();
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
    final source = _FakeLevelRepository(_chart)..nextError = StateError('bad');
    final viewModel = _createViewModel(
      _chart,
      _FakeAudioEngine(),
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

  testWidgets('READY and GO finish before the shared audio/chart anchor', (
    tester,
  ) async {
    final audio = _FakeAudioEngine();
    final viewModel = _createViewModel(_chart, audio);

    final preparation = viewModel.prepare();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 750));
    await tester.pump(const Duration(milliseconds: 500));
    expect(viewModel.countIn, 'READY');
    expect(audio.startCount, 0);
    await tester.pump(const Duration(milliseconds: 300));
    expect(viewModel.countIn, 'GO!');
    expect(audio.startCount, 1);
    await tester.pump(const Duration(milliseconds: 300));
    await preparation;
    expect(viewModel.phase, GameplayPhase.playing);
    expect(viewModel.countIn, isNull);

    audio.position = const Duration(seconds: 2);
    await viewModel.pause();
    expect(viewModel.phase, GameplayPhase.paused);
    expect(audio.pauseCount, 1);

    final resumption = viewModel.resume();
    expect(viewModel.phase, GameplayPhase.ready);
    expect(viewModel.countIn, 'READY');
    await tester.pump(const Duration(milliseconds: 300));
    expect(viewModel.countIn, 'GO!');
    await tester.pump(const Duration(milliseconds: 300));
    await resumption;
    expect(viewModel.phase, GameplayPhase.playing);
    expect(viewModel.countIn, isNull);
    expect(audio.resumeCount, 1);

    viewModel.dispose();
  });

  testWidgets('an audio focus interruption enters manual pause', (
    tester,
  ) async {
    final audio = _FakeAudioEngine();
    final viewModel = _createViewModel(_chart, audio);

    final preparation = viewModel.prepare();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 750));
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pump(const Duration(milliseconds: 300));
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
    final audio = _FakeAudioEngine();
    final viewModel = _createViewModel(_chart, audio);

    final preparation = viewModel.prepare();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 750));
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pump(const Duration(milliseconds: 300));
    await preparation;

    viewModel.setBeatForTesting(7);
    expect(viewModel.sectionSlideProgress, 0);
    expect(viewModel.vegetableSkinForSection(0), 0);
    expect(viewModel.vegetableSkinForSection(1), 1);
    expect(viewModel.vegetableSkinForSection(2), 2);
    expect(viewModel.vegetableSkinForSection(3), 0);
    viewModel.setBeatForTesting(7.5);
    expect(viewModel.sectionSlideProgress, 0.5);
    viewModel.setBeatForTesting(8);
    expect(viewModel.workspaceSection?.index, 1);
    expect(viewModel.sectionSlideProgress, 0);

    viewModel.setBeatForTesting(7.5);
    expect(viewModel.sectionSmileProgress, 0);

    audio.position = _chart.timeline.durationAtBeat(4);
    viewModel.press();
    expect(viewModel.sectionSmileProgress, 0);

    viewModel.setBeatForTesting(4.125);
    expect(viewModel.sectionSmileProgress, closeTo(0.5, 0.000001));
    expect(viewModel.onionLift, greaterThan(0));

    viewModel.setBeatForTesting(4.5);
    expect(viewModel.sectionSmileProgress, 1);
    expect(viewModel.onionLift, 0);

    viewModel.setBeatForTesting(8);
    expect(viewModel.sectionSmileProgress, 0);

    viewModel.dispose();
  });

  testWidgets('sprite stage decodes and paints the supplied atlases', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(1280, 720));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final viewModel = _createViewModel(_chart, _FakeAudioEngine())
      ..initializeForTesting(_chart, beat: 4);

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(body: GardenStage(viewModel: viewModel)),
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
    final audio = _FakeAudioEngine();
    final viewModel = _createViewModel(chart, audio)
      ..initializeForTesting(chart);

    for (var index = 0; index < hairs.length; index++) {
      audio.position = chart.timeline.durationAtBeat(hairs[index].targetBeat);
      viewModel.press();
      expect(viewModel.visibleSectionPluckCount, index + 1);
    }
    viewModel.setBeatForTesting(8);
    expect(viewModel.visibleSectionPluckCount, 0);
    viewModel.dispose();
  });

  test(
    'pluck effect captures the hit position instead of following motion',
    () {
      final audio = _FakeAudioEngine();
      final viewModel = _createViewModel(_chart, audio)
        ..initializeForTesting(_chart);

      audio.position = _chart.timeline.durationAtBeat(4);
      viewModel.press();
      final effect = viewModel.pluckEffectEvent;

      expect(effect, isNotNull);
      expect(effect!.cue.id, 0);
      expect(effect.jawBeat, 4);
      expect(effect.pullProgress, 0);

      viewModel.setBeatForTesting(5);
      expect(viewModel.pluckEffectEvent, same(effect));
      expect(viewModel.pluckEffectEvent!.jawBeat, 4);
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
    final audio = _FakeAudioEngine();
    final viewModel = _createViewModel(chart, audio)
      ..initializeForTesting(chart);

    audio.position = chart.timeline.durationAtBeat(4);
    viewModel.press();

    expect(viewModel.session!.activeHold, isNotNull);
    expect(viewModel.pluckEffectEvent, isNull);

    audio.position = chart.timeline.durationAtBeat(4.5);
    for (var frame = 0; frame < 8; frame++) {
      viewModel.onFrame();
    }

    expect(viewModel.session!.activeHold, isNull);
    expect(viewModel.pluckEffectEvent, isNotNull);
    expect(viewModel.pluckEffectEvent!.cue.id, 0);
    expect(viewModel.pluckEffectEvent!.pullProgress, 1);
    viewModel.dispose();
  });

  test('input calibration shifts judgement without shifting rendering', () {
    final audio = _FakeAudioEngine();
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

    expect(viewModel.beat, closeTo(3.88, 0.000001));
    expect(viewModel.session!.perfectCount, 1);
    expect(
      viewModel.session!.runtimeFor(_chart.hairs.first).judgedAt,
      const Duration(milliseconds: 1940),
    );
    viewModel.dispose();
  });

  test('frame updates do not notify coarse UI listeners', () {
    final viewModel = _createViewModel(_chart, _FakeAudioEngine())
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
    final audio = _FakeAudioEngine();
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
    final audio = _FakeAudioEngine();
    final viewModel = _createViewModel(_chart, audio)
      ..initializeForTesting(_chart);
    audio
      ..position = _chart.timeline.durationAtBeat(4)
      ..resetPositionReadCount();

    viewModel.press();

    expect(audio.positionReadCount, 1);
    expect(viewModel.session!.perfectCount, 1);
    viewModel.dispose();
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

GameplayViewModel _createViewModel(
  RhythmChart chart,
  _FakeAudioEngine audio, {
  _FakeLevelRepository? source,
  GameplaySettings settings = const GameplaySettings(),
}) => GameplayViewModel(
  levelId: LevelId.bundledMvp,
  levelRepository: source ?? _FakeLevelRepository(chart),
  audio: audio,
  settingsRepository: _FakeSettingsRepository(settings),
  logger: const _SilentLogger(),
);

class _FakeLevelRepository implements RhythmLevelRepository {
  _FakeLevelRepository(this.chart);

  final RhythmChart chart;
  int loadCount = 0;
  Error? nextError;

  @override
  Future<RhythmLevel> load(LevelId id) async {
    loadCount++;
    if (nextError case final error?) {
      nextError = null;
      throw error;
    }
    return RhythmLevel(
      id: id,
      chart: chart,
      audioSource: const BundledLevelAudioSource('test-song'),
    );
  }
}

class _FakeSettingsRepository implements GameplaySettingsRepository {
  _FakeSettingsRepository(this.settings);

  GameplaySettings settings;

  @override
  Future<GameplaySettings> load() async => settings;

  @override
  Future<void> save(GameplaySettings settings) async {
    this.settings = settings;
  }
}

class _SilentLogger implements AppLogger {
  const _SilentLogger();

  @override
  void error(String message, {Object? error, StackTrace? stackTrace}) {}

  @override
  void info(String message) {}
}

class _FakeAudioEngine implements RhythmAudioEngine {
  final StreamController<RhythmPlaybackState> _processing =
      StreamController.broadcast();
  final StreamController<void> _interruptions = StreamController.broadcast();

  Duration _position = Duration.zero;
  int positionReadCount = 0;
  int pauseCount = 0;
  int prepareCount = 0;
  int resumeCount = 0;
  int startCount = 0;

  @override
  Duration get position {
    positionReadCount++;
    return _position;
  }

  set position(Duration value) => _position = value;

  void resetPositionReadCount() => positionReadCount = 0;

  @override
  Stream<RhythmPlaybackState> get processingStateStream => _processing.stream;

  @override
  Stream<void> get interruptionStream => _interruptions.stream;

  void interrupt() => _interruptions.add(null);

  @override
  Future<void> prepare(RhythmLevel level) async {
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
