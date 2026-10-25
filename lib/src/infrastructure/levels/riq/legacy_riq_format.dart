import '../../../features/levels/domain/rhythm_chart.dart';
import 'chart_assembly.dart';
import 'riq_chart_format.dart';
import 'riq_values.dart';

/// Original RIQ archive: explicit `simple interval` entities own the hairs
/// that grow inside them. It is the fallback for any root the newer formats
/// do not claim.
final class LegacyRiqFormat implements RiqChartFormat {
  const LegacyRiqFormat();

  static const _interval = 'rhythmTweezers/simple interval';
  static const _shortHair = 'rhythmTweezers/short hair';
  static const _longHair = 'rhythmTweezers/long hair';

  /// Beats of outro kept after the last section.
  static const _endTailBeats = 4;

  @override
  bool accepts(Map<String, dynamic> root) => true;

  @override
  RhythmChart parse(Map<String, dynamic> root) {
    final entities = riqEntitiesByBeat(root, formatName: 'RIQ');
    final properties = root['properties'] as Map<String, dynamic>?;
    final tempoPoints = _tempoPoints(root, properties);

    final intervals = [
      for (final entry in entities)
        if (entry['datamodel'] == _interval) entry,
    ];
    final hairEvents = [
      for (final entry in entities)
        if (entry['datamodel'] == _shortHair || entry['datamodel'] == _longHair)
          entry,
    ];

    final cues = HairCueFactory();
    final sections = <RhythmSection>[];
    for (
      var sectionIndex = 0;
      sectionIndex < intervals.length;
      sectionIndex++
    ) {
      final interval = intervals[sectionIndex];
      final start = riqNumber(interval['beat']);
      final length = riqPositiveNumber(interval['length'], 'interval.length');
      final hairs = <HairCue>[];
      for (final entry in hairEvents) {
        final growBeat = riqNumber(entry['beat']);
        if (growBeat < start || growBeat >= start + length) continue;
        hairs.add(
          cues.create(
            sectionIndex: sectionIndex,
            localIndex: hairs.length,
            growBeat: growBeat,
            patternLength: length,
            track: riqNumber(riqDynamicData(entry)['track']).round(),
            isLong: entry['datamodel'] == _longHair,
          ),
        );
      }
      sections.add(
        RhythmSection(
          index: sectionIndex,
          startBeat: start,
          patternLength: length,
          hairs: hairs,
          vegetableType: riqNumber(riqDynamicData(interval)['type'] ?? 0)
              .round(),
        ),
      );
    }

    if (sections.isEmpty) {
      throw const FormatException(
        'The RIQ contains no Rhythm Tweezers intervals.',
      );
    }

    final tickBeats = root['tickBeats'] == null
        ? inferTickBeats(sections)
        : riqPositiveNumber(root['tickBeats'], 'tickBeats');
    final longHoldBeats = root['longHoldBeats'] == null
        ? tickBeats * 2
        : riqPositiveNumber(root['longHoldBeats'], 'longHoldBeats');
    return RhythmChart(
      title: properties?['remixtitle'] as String? ?? fallbackChartTitle,
      timeline: BeatTimeline(tempoPoints),
      sections: withLongHoldBeats(sections, longHoldBeats),
      endBeat: sections.last.endBeat + _endTailBeats,
      tickBeats: tickBeats,
    );
  }

  static List<TempoPoint> _tempoPoints(
    Map<String, dynamic> root,
    Map<String, dynamic>? properties,
  ) {
    final rawChanges = root['tempoChanges'] as List<dynamic>? ?? const [];
    final points = [
      for (final entry in rawChanges.cast<Map<String, dynamic>>())
        TempoPoint(
          beat: riqNumber(entry['beat']),
          bpm: riqPositiveNumber(
            entry['bpm'] ?? riqDynamicData(entry)['tempo'],
            'tempoChanges.bpm',
          ),
        ),
    ];
    if (points.isNotEmpty) return points;

    final archiveTempo = properties?['remixtempo'];
    if (archiveTempo == null) {
      throw const FormatException('The RIQ contains no tempo information.');
    }
    return [
      TempoPoint(
        beat: 0,
        bpm: riqPositiveNumber(archiveTempo, 'properties.remixtempo'),
      ),
    ];
  }
}
