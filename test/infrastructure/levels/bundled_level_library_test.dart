import 'package:flutter_test/flutter_test.dart';
import 'package:rhythm_tweezers/src/features/levels/domain/game_mode.dart';
import 'package:rhythm_tweezers/src/features/levels/domain/level_catalog.dart';
import 'package:rhythm_tweezers/src/features/levels/domain/level_id.dart';
import 'package:rhythm_tweezers/src/features/levels/domain/rhythm_level.dart';
import 'package:rhythm_tweezers/src/infrastructure/levels/bundled/bundled_level_library.dart';

final _level1 = LevelId('bundled:classic');
final _level2 = LevelId('bundled:groove');

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('bundled catalog reserves three slots before the two levels', () async {
    final catalog = await BundledLevelLibrary().loadCatalog();

    expect(catalog.entries.map((entry) => entry.number), [1, 2, 3, 4, 5]);
    expect(catalog.entries.map((entry) => entry.available), [
      false,
      false,
      false,
      true,
      true,
    ]);
    expect(catalog.entries[3].id, _level1);
    expect(catalog.entries[4].id, _level2);
    expect(catalog.entries[3].unlock, isA<AlwaysUnlocked>());
    expect(catalog.entries[4].unlock, PerfectClearRequirement(_level1));
  });

  test('a coming-soon slot has no playable package', () async {
    final library = BundledLevelLibrary();
    final slot = (await library.loadCatalog()).entries.first;

    await expectLater(library.load(slot.id), throwsArgumentError);
  });

  test('level 2 package keeps its chart and song together', () async {
    final level = await BundledLevelLibrary().load(_level2);

    expect(level.id, _level2);
    expect(
      level.audioSource,
      isA<BundledLevelAudioSource>().having(
        (source) => source.assetPath,
        'assetPath',
        'assets/levels/groove/music.mp3',
      ),
    );
    expect(level.chart.sections, hasLength(13));
    expect(level.chart.noteCount, 151);
    expect(level.chart.timeline.points.single.bpm, 95);
    expect(
      level.chart.timeline.audioStartOffset,
      const Duration(microseconds: 161905),
    );
    expect(level.chart.sections.first.startBeat, 8);
    expect(level.chart.sections.first.completionCueBeat, 15.5);
    expect(level.chart.sections[11].completionCueBeat, 103.5);
    expect(level.chart.endBeat, 116);
    expect(level.chart.tickBeats, 0.125);
  });

  test('level 1 package uses the same Remix package contract', () async {
    final level = await BundledLevelLibrary().load(_level1);
    final chart = level.chart;

    expect(
      level.audioSource,
      isA<BundledLevelAudioSource>().having(
        (source) => source.assetPath,
        'assetPath',
        'assets/levels/classic/music.flac',
      ),
    );
    expect(chart.sections, hasLength(36));
    expect(chart.noteCount, 243);
    // The file's 2.1 s of leading silence is trimmed; beat zero now sits
    // that far before the audio starts, so every cue keeps its music time.
    expect(
      chart.timeline.audioStartOffset,
      const Duration(milliseconds: -2100),
    );
    expect(
      chart.timeline.durationAtBeat(chart.sections.first.startBeat),
      const Duration(microseconds: 5625000 - 2100000),
    );
    expect(chart.timeline.beatAt(Duration.zero), closeTo(4.83, 0.001));
    expect(chart.timeline.points.single.bpm, 138);
    expect(chart.tickBeats, 0.25);
    expect(chart.sections.first.completionCueBeat, 20.4375);
    expect(chart.sections.last.completionCueBeat, 300.4375);
    expect(chart.endBeat, 304.9375);
  });

  test('unknown bundled level is rejected', () async {
    await expectLater(
      BundledLevelLibrary().load(LevelId('bundled:missing')),
      throwsArgumentError,
    );
  });

  group('catalog manifest', () {
    String manifest(String levels) =>
        '{"format": "${BundledCatalogManifest.format}", "levels": [$levels]}';

    test('numbers levels by position and resolves package paths', () {
      final parsed = BundledCatalogManifest.parse(
        manifest('''
          {"id": "a", "comingSoon": true},
          {"id": "b", "title": "Second", "package": "levels/b",
           "chart": "remix.json", "music": "music.mp3",
           "unlock": {"perfect": "a"}}
        '''),
      );
      final package = parsed.packages[LevelId('b')]!;

      expect(parsed.catalog.entries.map((entry) => entry.number), [1, 2]);
      expect(parsed.catalog.entries.first.available, isFalse);
      expect(parsed.catalog.entries.last.title, 'Second');
      expect(
        parsed.catalog.entries.last.unlock,
        PerfectClearRequirement(LevelId('a')),
      );
      expect(parsed.packages.keys, [LevelId('b')]);
      expect(package.chartAssetPath, 'levels/b/remix.json');
      expect(package.musicAssetPath, 'levels/b/music.mp3');
    });

    test('an unlock rule may name the mode of the perfect', () {
      const playable =
          '"package": "levels/x", "chart": "remix.json", "music": "m.mp3"';
      final parsed = BundledCatalogManifest.parse(
        manifest('''
          {"id": "a", $playable},
          {"id": "b", $playable, "unlock": {"perfect": "a", "mode": "hard"}}
        '''),
      );

      expect(
        parsed.catalog.entries.last.unlock,
        PerfectClearRequirement(LevelId('a'), mode: GameMode.hard),
      );
      for (final rule in [
        '{"perfect": "a", "mode": "expert"}',
        '{"perfect": "a", "speed": 2}',
      ]) {
        expect(
          () => BundledCatalogManifest.parse(
            manifest(
              '{"id": "a", $playable}, {"id": "b", $playable, "unlock": $rule}',
            ),
          ),
          throwsFormatException,
          reason: rule,
        );
      }
    });

    test('rejects manifests that would hide or break a level', () {
      const playable =
          '"package": "levels/a", "chart": "remix.json", "music": "m.mp3"';
      for (final source in [
        '[]',
        '{"format": "something-else", "levels": [{"id": "a"}]}',
        manifest(''),
        manifest('42'),
        manifest('{"id": "", $playable}'),
        manifest('{"id": "a", "title": " ", $playable}'),
        manifest('{"id": "a", "package": "levels/a", "chart": "remix.json"}'),
        manifest('{"id": "a", $playable, "unlock": {"score": 90}}'),
        manifest('{"id": "a", $playable, "unlock": {"perfect": "missing"}}'),
        manifest('{"id": "a", $playable}, {"id": "a", $playable}'),
      ]) {
        expect(
          () => BundledCatalogManifest.parse(source),
          throwsFormatException,
          reason: source,
        );
      }
    });
  });
}
