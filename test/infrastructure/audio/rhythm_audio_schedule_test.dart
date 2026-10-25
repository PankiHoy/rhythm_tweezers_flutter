import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:rhythm_tweezers/src/features/levels/domain/rhythm_chart.dart';
import 'package:rhythm_tweezers/src/infrastructure/audio/rhythm_audio_schedule.dart';
import 'package:rhythm_tweezers/src/infrastructure/levels/riq/riq_chart_parser.dart';

import '../../support/chart_fixtures.dart';

void main() {
  test('a shipped chart builds one ordered automatic-audio manifest', () {
    final source = File('assets/levels/classic/remix.json').readAsStringSync();
    final chart = const RiqChartParser().parse(source);
    final schedule = RhythmAudioSchedule.fromChart(chart);

    expect(chart.timeline.points.single.bpm, 138);
    expect(chart.tickBeats, 0.25);
    expect(
      chart.hairs
          .where((cue) => cue.isLong)
          .every((cue) => cue.holdBeats == chart.tickBeats * 2),
      isTrue,
    );
    expect(schedule.events, hasLength(chart.noteCount + chart.sections.length));
    expect(
      schedule.events.map((event) => event.position),
      orderedEquals(
        schedule.events.map((event) => event.position).toList()..sort(),
      ),
    );
    // Every one-shot is capped to one tick at 138 BPM (108.7 ms).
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
    // Section-end cues come from the chart's authored completion markers.
    expect(
      schedule.events
          .where((event) => event.type == RhythmAudioEventType.sectionEnd)
          .map((event) => event.beat),
      orderedEquals(chart.sections.map((section) => section.completionCueBeat)),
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

  test('playback resumes with the first sound after its start position', () {
    final chart = chartWithSections([
      [0, 1, 2],
    ]);
    final schedule = RhythmAudioSchedule.fromChart(chart);
    final positions = [for (final event in schedule.events) event.position];
    expect(positions, [
      Duration.zero,
      const Duration(milliseconds: 500),
      const Duration(seconds: 1),
      // Section-end cue at beat 8 − 0.65.
      const Duration(milliseconds: 3675),
    ]);

    expect(schedule.firstIndexAfter(const Duration(seconds: -1)), 0);
    // A sound exactly on the start position has already been heard.
    expect(schedule.firstIndexAfter(Duration.zero), 1);
    expect(schedule.firstIndexAfter(const Duration(milliseconds: 499)), 1);
    expect(schedule.firstIndexAfter(const Duration(milliseconds: 500)), 2);
    expect(schedule.firstIndexAfter(const Duration(seconds: 2)), 3);
    expect(schedule.firstIndexAfter(const Duration(seconds: 4)), 4);
  });

  test('simultaneous sounds keep a stable order by kind', () {
    final chart = RhythmChart(
      title: 'Same beat',
      timeline: steadyTimeline(),
      sections: [
        RhythmSection(
          index: 0,
          startBeat: 0,
          patternLength: 4,
          hairs: [
            hairCue(id: 0, growBeat: 1, kind: HairKind.long, holdBeats: 0.5),
            hairCue(id: 1, growBeat: 1, localIndex: 1),
          ],
          completionCueBeat: 1,
        ),
      ],
      endBeat: 8,
      tickBeats: 0.25,
    );

    final schedule = RhythmAudioSchedule.fromChart(chart);

    expect(schedule.events.map((event) => event.type), [
      RhythmAudioEventType.hairSet,
      RhythmAudioEventType.longHairSet,
      RhythmAudioEventType.sectionEnd,
    ]);
    // Hair sounds are clipped to one tick; the section cue rings out.
    expect(schedule.events.first.duration, const Duration(milliseconds: 125));
    expect(schedule.events.last.duration, isNull);
  });
}
