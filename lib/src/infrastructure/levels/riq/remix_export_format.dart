import '../../../features/levels/domain/rhythm_chart.dart';
import 'chart_assembly.dart';
import 'riq_chart_format.dart';
import 'riq_values.dart';

/// Remix editor export: tempo trackers, hair growth events, `cashier`
/// section-completion markers, and an end entity. The archive names no
/// sections, so they are recovered from the marker spacing.
final class RemixExportFormat implements RiqChartFormat {
  const RemixExportFormat();

  static const _shortHair = 'rhythmTweezers/appear';
  static const _longHair = 'rhythmTweezers/longAppear';
  static const _sectionMarker = 'rhythmTweezers/cashier';
  static const _endMarker = 'special_endEntity';

  @override
  bool accepts(Map<String, dynamic> root) =>
      root['trackers'] is Map<String, dynamic>;

  @override
  RhythmChart parse(Map<String, dynamic> root) {
    final entities = riqEntitiesByBeat(root, formatName: 'Remix export');
    final growthEvents = [
      for (final entry in entities)
        if (entry['datamodel'] == _shortHair || entry['datamodel'] == _longHair)
          entry,
    ];
    if (growthEvents.isEmpty) {
      throw const FormatException(
        'The Remix export contains no Rhythm Tweezers hair events.',
      );
    }

    final tempoPoints = _tempoPoints(root);
    final markerBeats = _beatsOf(entities, _sectionMarker)..sort();
    if (markerBeats.length < 2) {
      throw const FormatException(
        'The Remix export contains too few section markers.',
      );
    }
    final sectionStride = _median([
      for (var index = 1; index < markerBeats.length; index++)
        markerBeats[index] - markerBeats[index - 1],
    ]);
    if (!sectionStride.isFinite || sectionStride <= 0) {
      throw const FormatException('Invalid section spacing in Remix export.');
    }
    final patternLength = sectionStride / 2;
    final firstSectionBeat = riqNumber(growthEvents.first['beat']);
    final lastGrowthBeat = riqNumber(growthEvents.last['beat']);
    final sectionCount =
        ((lastGrowthBeat - firstSectionBeat) / sectionStride).floor() + 1;
    if (sectionCount <= 0 || sectionCount > maxChartSections) {
      throw const FormatException(
        'The Remix export contains too many sections.',
      );
    }

    final completionBeats = <int, double>{};
    for (final markerBeat in markerBeats) {
      final sectionIndex = ((markerBeat - firstSectionBeat) / sectionStride)
          .floor();
      if (sectionIndex >= 0 && sectionIndex < sectionCount) {
        completionBeats[sectionIndex] = markerBeat;
      }
    }

    final cues = HairCueFactory();
    final sections = <RhythmSection>[];
    for (var sectionIndex = 0; sectionIndex < sectionCount; sectionIndex++) {
      final startBeat = firstSectionBeat + sectionIndex * sectionStride;
      final hairs = <HairCue>[];
      for (final entry in growthEvents) {
        final growBeat = riqNumber(entry['beat']);
        if (growBeat < startBeat || growBeat >= startBeat + patternLength) {
          continue;
        }
        hairs.add(
          cues.create(
            sectionIndex: sectionIndex,
            localIndex: hairs.length,
            growBeat: growBeat,
            patternLength: patternLength,
            track: riqNumber(entry['track'] ?? 1).round(),
            isLong: entry['datamodel'] == _longHair,
          ),
        );
      }
      sections.add(
        RhythmSection(
          index: sectionIndex,
          startBeat: startBeat,
          patternLength: patternLength,
          hairs: hairs,
          completionCueBeat: completionBeats[sectionIndex],
        ),
      );
    }

    final endMarkers = _beatsOf(entities, _endMarker);
    final endBeat = endMarkers.isEmpty
        ? sections.last.endBeat + patternLength
        : endMarkers.reduce((left, right) => left > right ? left : right);
    if (endBeat < sections.last.endBeat) {
      throw const FormatException(
        'The Remix end marker precedes the final section.',
      );
    }
    final tickBeats = inferTickBeats(sections);
    final musicStartSec = riqNumber(root['musicStartSec'] ?? 0);
    return RhythmChart(
      title: root['title'] as String? ?? fallbackChartTitle,
      timeline: BeatTimeline(
        tempoPoints,
        audioStartOffset: Duration(
          microseconds: (-musicStartSec * Duration.microsecondsPerSecond)
              .round(),
        ),
      ),
      sections: withLongHoldBeats(sections, tickBeats * 2),
      endBeat: endBeat,
      tickBeats: tickBeats,
    );
  }

  static List<double> _beatsOf(
    List<Map<String, dynamic>> entities,
    String datamodel,
  ) => [
    for (final entry in entities)
      if (entry['datamodel'] == datamodel) riqNumber(entry['beat']),
  ];

  static List<TempoPoint> _tempoPoints(Map<String, dynamic> root) {
    final trackers = root['trackers'] as Map<String, dynamic>?;
    final tempos = trackers?['tempos'] as Map<String, dynamic>?;
    final rawPoints = tempos?['trackers'] as List<dynamic>?;
    if (rawPoints == null || rawPoints.isEmpty) {
      throw const FormatException('The Remix export contains no tempo map.');
    }
    return [
      for (final entry in rawPoints.cast<Map<String, dynamic>>())
        TempoPoint(
          beat: riqNumber(entry['beat']),
          bpm: riqPositiveNumber(entry['bpm'], 'trackers.tempos.bpm'),
        ),
    ];
  }

  static double _median(List<double> values) {
    if (values.isEmpty) return double.nan;
    final sorted = List<double>.of(values)..sort();
    final middle = sorted.length ~/ 2;
    return sorted.length.isOdd
        ? sorted[middle]
        : (sorted[middle - 1] + sorted[middle]) / 2;
  }
}
