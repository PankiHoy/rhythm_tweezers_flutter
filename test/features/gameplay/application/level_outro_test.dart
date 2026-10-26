import 'dart:async';
import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:rhythm_tweezers/src/features/gameplay/application/gameplay_run.dart';
import 'package:rhythm_tweezers/src/features/gameplay/application/level_outro.dart';
import 'package:rhythm_tweezers/src/features/gameplay/application/song_end_signal.dart';
import 'package:rhythm_tweezers/src/features/levels/domain/game_mode.dart';
import 'package:rhythm_tweezers/src/features/levels/domain/level_id.dart';

import '../../../support/chart_fixtures.dart';
import '../../../support/gameplay_fakes.dart';

final _levelId = LevelId('test:level');
final _chart = chartWithSections([
  [0],
]);

void main() {
  late FakeRhythmAudioEngine audio;
  late FakeResultRecorder recorder;
  late RecordingLogger logger;

  LevelOutro outro({bool recording = true}) => LevelOutro(
    levelId: _levelId,
    audio: audio,
    logger: logger,
    resultRecorder: recording ? recorder : null,
  );

  GameplayRun perfectRun() {
    final run = GameplayRun(_chart, random: math.Random(1));
    run.session.registerPress(_chart.timeline.durationAtBeat(4));
    return run;
  }

  setUp(() {
    audio = FakeRhythmAudioEngine();
    recorder = FakeResultRecorder();
    logger = RecordingLogger();
  });

  test('concluding judges the run and records its result once', () {
    final outcome = outro().conclude(perfectRun(), _chart.duration);

    expect(outcome.review.result.score, 100);
    expect(outcome.review.result.isPerfect, isTrue);
    expect(recorder.calls.single, (
      _levelId,
      GameMode.normal,
      outcome.review.result,
    ));
    expect(outcome.recorded, same(recorder.lastResult));
    expect(audio.longPullStops, 1, reason: 'no pull voice outlives the run');
    expect(audio.celebrations, 0);
  });

  test('a Hard outro records its result under Hard', () {
    final outcome = LevelOutro(
      levelId: _levelId,
      mode: GameMode.hard,
      audio: audio,
      logger: logger,
      resultRecorder: recorder,
    ).conclude(perfectRun(), _chart.duration);

    expect(recorder.calls.single.$2, GameMode.hard);
    expect(outcome.review.result.isPerfect, isTrue);
  });

  test('the results fade out what is left of the song', () {
    outro().end();
    expect(audio.lastStopFade, LevelOutro.songFadeOut);
  });

  test('an unbound recorder leaves the outcome without progress', () {
    final outcome = outro(recording: false)
        .conclude(perfectRun(), _chart.duration);

    expect(outcome.review.result.score, 100);
    expect(outcome.recorded, isNull);
  });

  test('a recorder failure is logged and keeps the review', () {
    recorder.error = StateError('disk full');

    final outcome = outro().conclude(perfectRun(), _chart.duration);

    expect(outcome.review.result.isPerfect, isTrue);
    expect(outcome.recorded, isNull);
    expect(logger.errors, ['Could not record the level result.']);
  });

  testWidgets('the celebration lasts its minimum and the whole outro', (
    tester,
  ) async {
    final songEnd = SongEndSignal();
    var over = false;
    unawaited(
      outro()
          .celebrate(songEnd, outro: const Duration(seconds: 10))
          .then((_) => over = true),
    );
    expect(audio.celebrations, 1, reason: 'the fanfare starts immediately');

    await tester.pump(LevelOutro.celebrationDuration);
    expect(over, isFalse, reason: 'the song is still playing');

    songEnd.markEnded();
    await tester.pump();
    expect(over, isTrue);
  });

  testWidgets('a song that ended early still gets the full celebration', (
    tester,
  ) async {
    final songEnd = SongEndSignal()..markEnded();
    var over = false;
    unawaited(
      outro().celebrate(songEnd, outro: Duration.zero).then((_) => over = true),
    );

    await tester.pump(
      LevelOutro.celebrationDuration - const Duration(milliseconds: 1),
    );
    expect(over, isFalse);
    await tester.pump(const Duration(milliseconds: 1));
    expect(over, isTrue);
  });

  test('ending the outro stops the song', () {
    outro().end();

    expect(audio.stopCount, 1);
  });
}
