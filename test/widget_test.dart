import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rhythm_tweezers/src/features/levels/domain/level_id.dart';
import 'package:rhythm_tweezers/src/features/levels/domain/rhythm_chart.dart';
import 'package:rhythm_tweezers/src/features/levels/domain/rhythm_level.dart';
import 'package:rhythm_tweezers/src/infrastructure/levels/riq/bundled_rhythm_level_repository.dart';
import 'package:rhythm_tweezers/src/infrastructure/levels/riq/riq_chart_parser.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test(
    'bundled repository keeps chart and song in one level package',
    () async {
      final level = await const BundledRhythmLevelRepository().load(
        LevelId.bundledMvp,
      );

      expect(level.id, LevelId.bundledMvp);
      expect(level.chart.noteCount, greaterThan(0));
      expect(
        level.audioSource,
        isA<BundledLevelAudioSource>().having(
          (source) => source.assetPath,
          'assetPath',
          'assets/levels/current/music.mp3',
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
    },
  );

  test('previous composition uses the same Remix package contract', () async {
    final source = await rootBundle.loadString(
      'assets/levels/previous/remix.json',
    );
    final chart = const RiqChartParser().parse(source);

    expect(chart.sections, hasLength(36));
    expect(chart.noteCount, 243);
    expect(chart.timeline.points.single.bpm, 138);
    expect(chart.tickBeats, 0.25);
    expect(chart.sections.first.completionCueBeat, 20.4375);
    expect(chart.sections.last.completionCueBeat, 300.4375);
    expect(chart.endBeat, 304.9375);
  });

  test('RIQ parser repeats short-hair patterns after the interval', () {
    const source = '''
    {
      "properties": {"remixtitle": "Fixture", "remixtempo": 120},
      "tempoChanges": [
        {"beat": 0, "dynamicData": {"tempo": 126}}
      ],
      "entities": [
        {"datamodel": "rhythmTweezers/simple interval", "beat": 4, "length": 4, "dynamicData": {"type": 2}},
        {"datamodel": "rhythmTweezers/short hair", "beat": 4.5, "length": 0.5, "dynamicData": {"track": 2}},
        {"datamodel": "rhythmTweezers/long hair", "beat": 5, "length": 0.5, "dynamicData": {"track": 1}}
      ]
    }
    ''';

    final chart = const RiqChartParser().parse(source);

    expect(chart.title, 'Fixture');
    expect(chart.sections, hasLength(1));
    expect(chart.noteCount, 2);
    expect(chart.sections.single.vegetableType, 2);
    expect(chart.hairs.first.growBeat, 4.5);
    expect(chart.hairs.first.targetBeat, 8.5);
    expect(chart.hairs.first.track, 2);
    expect(chart.hairs.first.kind, HairKind.short);
    expect(chart.hairs.last.kind, HairKind.long);
    expect(chart.hairs.last.holdBeats, 1);
    expect(chart.hairs.last.releaseBeat, 10);
    expect(chart.tickBeats, 0.5);
    expect(
      chart.sections.single.visualProgressAtBeat(chart.hairs.last.targetBeat),
      chart.sections.single.visualProgressForCue(chart.hairs.last),
    );
  });

  test('compact Tickflow import preserves section and long-hair timing', () {
    const source = '''
    {
      "title": "Imported",
      "bpm": 138,
      "audioStartBeat": 2,
      "firstSectionBeat": 14.9375,
      "sectionStride": 8,
      "patternLength": 4,
      "tickBeats": 0.25,
      "longHoldBeats": 0.25,
      "endTailBeats": 4,
      "patterns": [
        [[0, 0], [2, 3]],
        [[0.5, 0]]
      ]
    }
    ''';

    final chart = const RiqChartParser().parse(source);

    expect(chart.title, 'Imported');
    expect(chart.timeline.points.single.bpm, 138);
    expect(chart.sections, hasLength(2));
    expect(chart.sections.first.startBeat, 12.9375);
    expect(chart.sections.last.startBeat, 20.9375);
    expect(chart.hairs[1].kind, HairKind.long);
    expect(chart.hairs[1].targetBeat, 18.9375);
    expect(chart.hairs[1].holdBeats, 0.25);
    expect(chart.endBeat, 32.9375);
    expect(chart.tickBeats, 0.25);
    expect(chart.shortestTickDuration.inMicroseconds, 108696);
  });

  test(
    'explicit chart grid controls one-shot duration independently of files',
    () {
      const source = '''
    {
      "title": "Dense imported chart",
      "bpm": 138,
      "firstSectionBeat": 14.9375,
      "sectionStride": 8,
      "patternLength": 4,
      "tickBeats": 0.25,
      "patterns": [
        [[0, 0], [0.25, 0], [0.5, 3], [1.5, 0]]
      ]
    }
    ''';

      final chart = const RiqChartParser().parse(source);

      expect(chart.tickBeats, 0.25);
      expect(chart.shortestTickDuration.inMicroseconds, 108696);
      expect(
        chart.sections.single.completionCueBeat,
        chart.sections.single.endBeat - 0.65,
      );
    },
  );

  test('tempo changes from the archive work inside a section', () {
    const source = '''
    {
      "title": "Variable tempo",
      "tempoChanges": [
        {"beat": 0, "bpm": 120},
        {"beat": 5, "bpm": 240}
      ],
      "firstSectionBeat": 4,
      "sectionStride": 8,
      "patternLength": 4,
      "tickBeats": 0.25,
      "longHoldBeats": 0.25,
      "patterns": [
        [[0, 0], [2, 3]]
      ]
    }
    ''';

    final chart = const RiqChartParser().parse(source);

    expect(chart.timeline.points, hasLength(2));
    expect(chart.timeline.bpmAtBeat(4.5), 120);
    expect(chart.timeline.bpmAtBeat(5), 240);
    expect(chart.timeline.durationAtBeat(4), const Duration(seconds: 2));
    expect(
      chart.timeline.durationAtBeat(6),
      const Duration(milliseconds: 2750),
    );
    expect(chart.hairs.last.holdBeats, 0.25);
  });

  test('compact archive rebases raw tempo and events to audio start', () {
    const source = '''
    {
      "title": "Rebased tempo map",
      "tempoChanges": [
        {"beat": 0, "bpm": 120},
        {"beat": 1, "bpm": 240},
        {"beat": 3, "bpm": 60}
      ],
      "audioStartBeat": 2,
      "firstSectionBeat": 4,
      "sectionStride": 8,
      "patternLength": 4,
      "tickBeats": 0.25,
      "patterns": [[[0, 0]]]
    }
    ''';

    final chart = const RiqChartParser().parse(source);

    expect(chart.sections.single.startBeat, 2);
    expect(chart.timeline.points, hasLength(2));
    expect(chart.timeline.points.first.beat, 0);
    expect(chart.timeline.points.first.bpm, 240);
    expect(chart.timeline.points.last.beat, 1);
    expect(chart.timeline.points.last.bpm, 60);
    expect(
      chart.timeline.durationAtBeat(chart.sections.single.startBeat),
      const Duration(milliseconds: 1250),
    );
  });

  test('legacy grid inference recognizes decimal triplets', () {
    const source = '''
    {
      "properties": {"remixtitle": "Triplets", "remixtempo": 120},
      "entities": [
        {"datamodel": "rhythmTweezers/simple interval", "beat": 4, "length": 4},
        {"datamodel": "rhythmTweezers/short hair", "beat": 4.333333, "length": 0.5, "dynamicData": {"track": 1}},
        {"datamodel": "rhythmTweezers/short hair", "beat": 4.666667, "length": 0.5, "dynamicData": {"track": 1}}
      ]
    }
    ''';

    final chart = const RiqChartParser().parse(source);

    expect(chart.tickBeats, closeTo(1 / 3, 0.000001));
  });

  test('malformed and oversized RIQ input fails with FormatException', () {
    const parser = RiqChartParser();

    expect(() => parser.parse('[]'), throwsFormatException);
    expect(() => parser.parse('{"patterns": [[[]]]}'), throwsFormatException);
    expect(
      () => parser.parse(List.filled(16 * 1024 * 1024 + 1, ' ').join()),
      throwsFormatException,
    );
  });
}
