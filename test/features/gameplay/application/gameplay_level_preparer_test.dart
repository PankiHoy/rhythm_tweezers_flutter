import 'package:flutter_test/flutter_test.dart';
import 'package:rhythm_tweezers/src/features/gameplay/application/gameplay_failure.dart';
import 'package:rhythm_tweezers/src/features/gameplay/application/gameplay_level_preparer.dart';
import 'package:rhythm_tweezers/src/features/levels/domain/level_id.dart';
import 'package:rhythm_tweezers/src/features/settings/domain/gameplay_settings.dart';

import '../../../support/chart_fixtures.dart';
import '../../../support/gameplay_fakes.dart';

final _levelId = LevelId('test:level');
final _chart = chartWithSections([
  [0],
]);

void main() {
  late FakeLevelRepository levels;
  late FakeRhythmAudioEngine audio;
  late FakeSettingsRepository settings;
  late RecordingLogger logger;
  late GameplayLevelPreparer preparer;

  setUp(() {
    levels = FakeLevelRepository(_chart);
    audio = FakeRhythmAudioEngine();
    settings = FakeSettingsRepository();
    logger = RecordingLogger();
    preparer = GameplayLevelPreparer(
      levelRepository: levels,
      audio: audio,
      settingsRepository: settings,
      logger: logger,
    );
  });

  test('returns the chart and saved settings once audio is ready', () async {
    settings.settings = const GameplaySettings(
      inputOffset: Duration(milliseconds: 30),
    );

    final prepared = await preparer.prepare(_levelId, isCancelled: () => false);

    expect(prepared?.chart, same(_chart));
    expect(prepared?.settings.inputOffset, const Duration(milliseconds: 30));
    expect(audio.prepareCount, 1);
    expect(logger.errors, isEmpty);
  });

  test('unreadable settings fall back to defaults and are logged', () async {
    settings.loadError = StateError('corrupt prefs');

    final prepared = await preparer.prepare(_levelId, isCancelled: () => false);

    expect(prepared?.settings.inputOffset, Duration.zero);
    expect(logger.errors, hasLength(1));
    expect(audio.prepareCount, 1);
  });

  test('a level that cannot be read is a typed load failure', () async {
    final cause = const FormatException('bad chart');
    levels.nextError = cause;

    await expectLater(
      preparer.prepare(_levelId, isCancelled: () => false),
      throwsA(
        isA<LevelLoadFailure>()
            .having((failure) => failure.cause, 'cause', same(cause))
            .having((failure) => failure.stackTrace, 'stackTrace', isNotNull),
      ),
    );
    expect(audio.prepareCount, 0);
  });

  test('an audio engine that cannot start is a typed audio failure', () async {
    audio.prepareError = StateError('no output device');

    await expectLater(
      preparer.prepare(_levelId, isCancelled: () => false),
      throwsA(
        isA<AudioPreparationFailure>().having(
          (failure) => failure.message,
          'message',
          'Could not prepare game audio',
        ),
      ),
    );
  });

  test(
    'a screen closed while loading never touches the audio engine',
    () async {
      final prepared = await preparer.prepare(
        _levelId,
        isCancelled: () => true,
      );

      expect(prepared, isNull);
      expect(levels.loadCount, 1);
      expect(audio.prepareCount, 0);
    },
  );

  test('a screen closed while audio prepares gets no result', () async {
    final prepared = await preparer.prepare(
      _levelId,
      isCancelled: () => audio.prepareCount > 0,
    );

    expect(prepared, isNull);
    expect(audio.prepareCount, 1);
  });
}
