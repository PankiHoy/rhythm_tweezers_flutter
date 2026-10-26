import 'package:flutter_test/flutter_test.dart';
import 'package:rhythm_tweezers/src/features/gameplay/application/gameplay_clock.dart';
import 'package:rhythm_tweezers/src/features/gameplay/application/gameplay_level_preparer.dart';
import 'package:rhythm_tweezers/src/features/gameplay/application/level_outro.dart';
import 'package:rhythm_tweezers/src/features/gameplay/presentation/gameplay_state.dart';
import 'package:rhythm_tweezers/src/features/gameplay/presentation/gameplay_view_model.dart';
import 'package:rhythm_tweezers/src/features/levels/domain/level_id.dart';
import 'package:rhythm_tweezers/src/features/levels/domain/rhythm_chart.dart';

import '../../../support/chart_fixtures.dart';
import '../../../support/gameplay_fakes.dart';

final _level = LevelId('test:pause');

/// 120 BPM: a short hair answered at 2.0 s and a curly one at 2.5 s.
RhythmChart _chart() => RhythmChart(
  title: 'Pause',
  timeline: steadyTimeline(),
  sections: [
    RhythmSection(
      index: 0,
      startBeat: 0,
      patternLength: 4,
      hairs: [
        hairCue(id: 0, growBeat: 0),
        hairCue(
          id: 1,
          growBeat: 1,
          localIndex: 1,
          kind: HairKind.long,
          holdBeats: 0.5,
        ),
      ],
    ),
  ],
  endBeat: 8,
);

void main() {
  late FakeRhythmAudioEngine audio;
  late ManualClock clock;

  setUp(() {
    audio = FakeRhythmAudioEngine();
    clock = ManualClock();
  });

  /// A level started for real, so the song has begun and resumes in place.
  Future<GameplayViewModel> started(WidgetTester tester) async {
    final model = GameplayViewModel(
      levelId: _level,
      clock: GameplayClock(clock: clock),
      preparer: GameplayLevelPreparer(
        levelRepository: FakeLevelRepository(_chart()),
        audio: audio,
        settingsRepository: FakeSettingsRepository(),
        logger: RecordingLogger(),
      ),
      outro: LevelOutro(
        levelId: _level,
        audio: audio,
        logger: RecordingLogger(),
      ),
      audio: audio,
      logger: RecordingLogger(),
    );
    final preparation = model.prepare();
    await tester.pump(const Duration(milliseconds: 1250));
    await tester.pump(GameplayViewModel.countInMargin);
    await preparation;
    expect(model.phase, GameplayPhase.playing);
    return model;
  }

  void frameAt(GameplayViewModel model, int ms) {
    audio.position = Duration(milliseconds: ms);
    clock.elapsed = Duration(milliseconds: ms);
    model.onFrame();
  }

  testWidgets('the pause menu stops the music with a short fade', (
    tester,
  ) async {
    final model = await started(tester);

    await model.pause();
    expect(audio.lastPauseFade, GameplayViewModel.pauseFadeOut);
    model.dispose();
  });

  testWidgets('pausing twice and resuming twice is harmless', (tester) async {
    final model = await started(tester);
    frameAt(model, 500);

    await Future.wait([model.pause(), model.pause()]);
    expect(model.phase, GameplayPhase.paused);
    expect(audio.pauseCount, 1);

    final first = model.resume();
    final second = model.resume();
    await tester.pump(const Duration(seconds: 3));
    await Future.wait([first, second]);
    expect(model.phase, GameplayPhase.playing);
    expect(audio.resumeCount, 1);
    model.dispose();
  });

  testWidgets('taps on the paused stage are never judged', (tester) async {
    final model = await started(tester);
    frameAt(model, 1900);
    await model.pause();

    audio.position = const Duration(milliseconds: 2000);
    model
      ..press()
      ..release();
    expect(audio.perfectPluckTones, isEmpty);
    expect(audio.nearPlucks, 0);
    model.dispose();
  });

  testWidgets('a hold caught by the pause menu is let go cleanly', (
    tester,
  ) async {
    final model = await started(tester);
    frameAt(model, 2500);
    model.press();
    expect(model.stage.session!.activeHold, isNotNull);

    await model.pause();
    expect(model.stage.session!.activeHold, isNull);
    expect(audio.longPullStops, greaterThan(0));
    // The finger lifts over the pause menu; nothing is judged or breaks.
    model.release();
    expect(model.phase, GameplayPhase.paused);

    final resuming = model.resume();
    await tester.pump(const Duration(seconds: 3));
    await resuming;
    expect(model.phase, GameplayPhase.playing);
    model.dispose();
  });
}
