import 'package:flutter_test/flutter_test.dart';
import 'package:rhythm_tweezers/src/features/levels/domain/rhythm_chart.dart';
import 'package:rhythm_tweezers/src/infrastructure/levels/riq/riq_chart_parser.dart';

void main() {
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

  group('Remix export', () {
    const defaultEntities = '''
      {"datamodel": "rhythmTweezers/appear", "beat": 8, "track": 2},
      {"datamodel": "rhythmTweezers/longAppear", "beat": 9},
      {"datamodel": "rhythmTweezers/cashier", "beat": 15.5},
      {"datamodel": "rhythmTweezers/appear", "beat": 16.5},
      {"datamodel": "rhythmTweezers/cashier", "beat": 23.5},
      {"datamodel": "special_endEntity", "beat": 28}
    ''';

    String export({
      String tempos = '[{"beat": 0, "bpm": 120}]',
      String extra = '',
      String entities = defaultEntities,
    }) =>
        '''
        {
          "title": "Export",
          "trackers": {"tempos": {"trackers": $tempos}},
          $extra
          "entities": [$entities]
        }
        ''';

    test('recovers sections from the completion markers', () {
      final chart = const RiqChartParser().parse(export());

      expect(chart.title, 'Export');
      // Markers are 8 beats apart: a 4-beat call and a 4-beat response.
      expect(chart.sections.map((section) => section.startBeat), [8, 16]);
      expect(chart.sections.first.patternLength, 4);
      expect(chart.sections.first.completionCueBeat, 15.5);
      expect(chart.sections.last.completionCueBeat, 23.5);
      expect(chart.hairs.map((cue) => cue.kind), [
        HairKind.short,
        HairKind.long,
        HairKind.short,
      ]);
      expect(chart.hairs.map((cue) => cue.track), [2, 1, 1]);
      expect(chart.hairs.map((cue) => cue.targetBeat), [12, 13, 20.5]);
      expect(chart.hairs.map((cue) => cue.localIndex), [0, 1, 0]);
      expect(chart.tickBeats, 0.5);
      expect(chart.hairs[1].holdBeats, 1);
      expect(chart.endBeat, 28);
    });

    test('music start trims the audio lead-in off the timeline', () {
      final chart = const RiqChartParser().parse(
        export(extra: '"musicStartSec": 1.5,'),
      );

      expect(
        chart.timeline.audioStartOffset,
        const Duration(milliseconds: -1500),
      );
    });

    test('without an end marker the chart ends one pattern later', () {
      final chart = const RiqChartParser().parse(
        export(
          entities: '''
            {"datamodel": "rhythmTweezers/appear", "beat": 8},
            {"datamodel": "rhythmTweezers/cashier", "beat": 15.5},
            {"datamodel": "rhythmTweezers/cashier", "beat": 23.5}
          ''',
        ),
      );

      expect(chart.sections, hasLength(1));
      expect(chart.endBeat, 20);
    });

    test('rejects exports that cannot be laid out', () {
      const parser = RiqChartParser();

      // No tempo map.
      expect(() => parser.parse(export(tempos: '[]')), throwsFormatException);
      // No hairs.
      expect(
        () => parser.parse(
          export(
            entities: '''
              {"datamodel": "rhythmTweezers/cashier", "beat": 15.5},
              {"datamodel": "rhythmTweezers/cashier", "beat": 23.5}
            ''',
          ),
        ),
        throwsFormatException,
      );
      // One marker cannot give the section spacing.
      expect(
        () => parser.parse(
          export(
            entities: '''
              {"datamodel": "rhythmTweezers/appear", "beat": 8},
              {"datamodel": "rhythmTweezers/cashier", "beat": 15.5}
            ''',
          ),
        ),
        throwsFormatException,
      );
      // The end marker cuts into the last section.
      expect(
        () => parser.parse(
          export(
            entities: '''
              {"datamodel": "rhythmTweezers/appear", "beat": 8},
              {"datamodel": "rhythmTweezers/cashier", "beat": 15.5},
              {"datamodel": "rhythmTweezers/cashier", "beat": 23.5},
              {"datamodel": "special_endEntity", "beat": 10}
            ''',
          ),
        ),
        throwsFormatException,
      );
      // No entity list at all.
      expect(
        () => parser.parse('{"trackers": {"tempos": {"trackers": []}}}'),
        throwsFormatException,
      );
    });
  });

  group('format selection', () {
    test('a compact chart wins over export and legacy keys', () {
      final chart = const RiqChartParser().parse('''
        {
          "title": "Compact",
          "bpm": 120,
          "firstSectionBeat": 0,
          "sectionStride": 8,
          "patternLength": 4,
          "patterns": [[[0, 0]]],
          "trackers": {},
          "entities": []
        }
      ''');

      expect(chart.title, 'Compact');
      expect(chart.noteCount, 1);
    });

    test('an archive no format claims is rejected', () {
      expect(
        () => const RiqChartParser(formats: []).parse('{}'),
        throwsFormatException,
      );
    });

    test('unexpected value shapes become format errors, not crashes', () {
      const parser = RiqChartParser();

      for (final source in [
        'not json',
        '{"entities": "nope"}',
        '{"entities": [42], "properties": {"remixtempo": 120}}',
        '{"properties": {"remixtempo": 120}, "entities": []}',
        '{"entities": [{"datamodel": "rhythmTweezers/simple interval", '
            '"beat": 0, "length": 4}]}',
        '{"bpm": 120, "firstSectionBeat": 0, "sectionStride": 8, '
            '"patternLength": 4, "patterns": [[[5, 0]]]}',
        '{"bpm": -1, "firstSectionBeat": 0, "sectionStride": 8, '
            '"patternLength": 4, "patterns": [[[0, 0]]]}',
        '{"bpm": 120, "audioStartBeat": 4, "firstSectionBeat": 0, '
            '"sectionStride": 8, "patternLength": 4, "patterns": [[[0, 0]]]}',
        '{"bpm": 120, "firstSectionBeat": 0, "sectionStride": 8, '
            '"patternLength": 4, "patterns": []}',
      ]) {
        expect(
          () => parser.parse(source),
          throwsFormatException,
          reason: source,
        );
      }
    });
  });
}
