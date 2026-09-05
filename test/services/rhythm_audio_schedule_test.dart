import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:rhythm_tweezers/src/infrastructure/audio/rhythm_audio_schedule.dart';
import 'package:rhythm_tweezers/src/infrastructure/levels/riq/rhmm_c00_chart_parser.dart';
import 'package:rhythm_tweezers/src/infrastructure/levels/riq/riq_chart_parser.dart';

void main() {
  test('the shipped chart builds one ordered automatic-audio manifest', () {
    final source = File('assets/riq/C00.bin').readAsBytesSync();
    final chart = const RhmmC00ChartParser().parse(source);
    final schedule = RhythmAudioSchedule.fromChart(chart);

    // C00 stores tempo as an integer 32 kHz duration, so retain its native
    // quantization instead of replacing it with a rounded hand-authored BPM.
    expect(chart.timeline.points.single.bpm, closeTo(138, 0.0001));
    expect(chart.tickBeats, 0.25);
    expect(chart.sections.first.startBeat, 12.9375);
    expect(
      chart.timeline.durationAtBeat(chart.sections.first.startBeat),
      const Duration(microseconds: 5625001),
    );
    expect(
      chart.hairs
          .where((cue) => cue.isLong)
          .every((cue) => cue.holdBeats == chart.tickBeats * 2),
      isTrue,
    );
    expect(chart.sections, hasLength(36));
    expect(chart.noteCount, 243);
    expect(chart.endBeat, 304.9375);
    expect(schedule.events, hasLength(chart.noteCount + chart.sections.length));
    expect(
      schedule.events.map((event) => event.position),
      orderedEquals(
        schedule.events.map((event) => event.position).toList()..sort(),
      ),
    );
    expect(
      schedule.events
          .where((event) => event.type != RhythmAudioEventType.sectionEnd)
          .every((event) {
            final micros = event.duration!.inMicroseconds;
            return micros >= 108695 && micros <= 108697;
          }),
      isTrue,
    );
    expect(
      schedule.events
          .where((event) => event.type == RhythmAudioEventType.sectionEnd)
          .every((event) => event.duration == null),
      isTrue,
    );
    expect(
      schedule.events
          .where((event) => event.type == RhythmAudioEventType.sectionEnd)
          .map((event) => event.beat),
      orderedEquals(chart.sections.map((section) => section.completionCueBeat)),
    );
    expect(
      chart.sections.every(
        (section) => section.completionCueBeat == section.endBeat - 0.65,
      ),
      isTrue,
    );
  });

  test('automatic sound positions and tick lengths follow archive tempo', () {
    const source = '''
    {
      "title": "Tempo map",
      "tempoChanges": [
        {"beat": 0, "bpm": 120},
        {"beat": 5, "bpm": 240}
      ],
      "firstSectionBeat": 4,
      "sectionStride": 8,
      "patternLength": 4,
      "tickBeats": 0.25,
      "patterns": [[[0, 0], [2, 0]]]
    }
    ''';
    final chart = const RiqChartParser().parse(source);
    final schedule = RhythmAudioSchedule.fromChart(chart);
    final growth = schedule.events
        .where((event) => event.type == RhythmAudioEventType.hairSet)
        .toList();

    expect(growth[0].position, const Duration(seconds: 2));
    expect(growth[0].duration, const Duration(milliseconds: 125));
    expect(growth[1].position, const Duration(milliseconds: 2750));
    expect(growth[1].duration, const Duration(microseconds: 62500));
  });
}
