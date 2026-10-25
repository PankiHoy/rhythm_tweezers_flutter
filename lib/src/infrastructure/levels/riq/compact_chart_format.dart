import '../../../features/levels/domain/rhythm_chart.dart';
import 'chart_assembly.dart';
import 'riq_chart_format.dart';
import 'riq_values.dart';

/// Hand-authored import format: evenly spaced sections, each a list of
/// `[offset, kind]` hair patterns, with beats counted from the raw project
/// start and rebased here onto the start of the audio.
final class CompactChartFormat implements RiqChartFormat {
  const CompactChartFormat();

  /// Pattern kind that marks a curly hair.
  static const _longHairKind = 3;

  @override
  bool accepts(Map<String, dynamic> root) => root['patterns'] is List<dynamic>;

  @override
  RhythmChart parse(Map<String, dynamic> root) {
    final rawPatterns = root['patterns'] as List<dynamic>;
    if (rawPatterns.length > maxChartSections) {
      throw const FormatException('The chart contains too many sections.');
    }
    final audioStartBeat = riqNumber(root['audioStartBeat'] ?? 0);
    if (audioStartBeat < 0) {
      throw const FormatException('audioStartBeat must be non-negative.');
    }
    final tempoPoints = _tempoPoints(root, audioStartBeat: audioStartBeat);
    final firstSectionBeat =
        riqNumber(root['firstSectionBeat']) - audioStartBeat;
    if (firstSectionBeat < 0) {
      throw const FormatException(
        'firstSectionBeat cannot precede audioStartBeat.',
      );
    }
    final sectionStride = riqPositiveNumber(
      root['sectionStride'],
      'sectionStride',
    );
    final patternLength = riqPositiveNumber(
      root['patternLength'],
      'patternLength',
    );
    final endTailBeats = riqNonNegativeNumber(
      root['endTailBeats'] ?? 0,
      'endTailBeats',
    );
    final explicitTickBeats = root['tickBeats'] == null
        ? null
        : riqPositiveNumber(root['tickBeats'], 'tickBeats');
    final explicitLongHoldBeats = root['longHoldBeats'] == null
        ? null
        : riqPositiveNumber(root['longHoldBeats'], 'longHoldBeats');

    final cues = HairCueFactory();
    final sections = <RhythmSection>[];
    for (
      var sectionIndex = 0;
      sectionIndex < rawPatterns.length;
      sectionIndex++
    ) {
      final startBeat = firstSectionBeat + sectionIndex * sectionStride;
      final pattern = rawPatterns[sectionIndex] as List<dynamic>;
      if (pattern.length > maxSectionHairs) {
        throw const FormatException('A section contains too many hair cues.');
      }
      final hairs = <HairCue>[];
      for (var localIndex = 0; localIndex < pattern.length; localIndex++) {
        final entry = pattern[localIndex] as List<dynamic>;
        if (entry.length < 2) {
          throw const FormatException(
            'Each compact hair cue needs an offset and kind.',
          );
        }
        if (cues.count >= maxChartEntities) {
          throw const FormatException('The chart contains too many hair cues.');
        }
        final localBeat = riqNonNegativeNumber(entry[0], 'hair.offset');
        if (localBeat >= patternLength) {
          throw const FormatException(
            'A hair cue must be inside its section pattern.',
          );
        }
        hairs.add(
          cues.create(
            sectionIndex: sectionIndex,
            localIndex: localIndex,
            growBeat: startBeat + localBeat,
            patternLength: patternLength,
            track: 1,
            isLong: riqNumber(entry[1]).round() == _longHairKind,
          ),
        );
      }
      sections.add(
        RhythmSection(
          index: sectionIndex,
          startBeat: startBeat,
          patternLength: patternLength,
          hairs: hairs,
        ),
      );
    }

    if (sections.isEmpty) {
      throw const FormatException('The compact chart contains no sections.');
    }
    final tickBeats = explicitTickBeats ?? inferTickBeats(sections);
    return RhythmChart(
      title: root['title'] as String? ?? fallbackChartTitle,
      timeline: BeatTimeline(tempoPoints),
      sections: withLongHoldBeats(
        sections,
        explicitLongHoldBeats ?? tickBeats * 2,
      ),
      endBeat: sections.last.endBeat + endTailBeats,
      tickBeats: tickBeats,
    );
  }

  /// Tempo map shifted so that beat zero is the first beat of the audio.
  static List<TempoPoint> _tempoPoints(
    Map<String, dynamic> root, {
    required double audioStartBeat,
  }) {
    final rawChanges = root['tempoChanges'] as List<dynamic>?;
    final points = <TempoPoint>[];
    if (rawChanges != null) {
      for (final rawEntry in rawChanges.cast<Map<String, dynamic>>()) {
        points.add(
          TempoPoint(
            beat: riqNumber(rawEntry['beat']),
            bpm: riqPositiveNumber(
              rawEntry['bpm'] ?? riqDynamicData(rawEntry)['tempo'],
              'tempoChanges.bpm',
            ),
          ),
        );
      }
    } else if (root['bpm'] != null) {
      points.add(
        TempoPoint(beat: 0, bpm: riqPositiveNumber(root['bpm'], 'bpm')),
      );
    }
    if (points.isEmpty) {
      throw const FormatException(
        'The level archive contains no tempo map or bpm.',
      );
    }
    points.sort((left, right) => left.beat.compareTo(right.beat));
    if (points.first.beat > audioStartBeat) {
      throw const FormatException('The tempo map must cover audioStartBeat.');
    }

    var bpmAtAudioStart = points.first.bpm;
    for (final point in points.skip(1)) {
      if (point.beat > audioStartBeat) break;
      bpmAtAudioStart = point.bpm;
    }
    return [
      TempoPoint(beat: 0, bpm: bpmAtAudioStart),
      for (final point in points)
        if (point.beat > audioStartBeat)
          TempoPoint(beat: point.beat - audioStartBeat, bpm: point.bpm),
    ];
  }
}
