import 'dart:convert';

import '../../../features/levels/domain/rhythm_chart.dart';

final class RiqChartParser {
  const RiqChartParser();

  RhythmChart parse(String source) {
    if (source.length > 16 * 1024 * 1024) {
      throw const FormatException('The level archive exceeds the 16 MB limit.');
    }
    try {
      final decoded = jsonDecode(source);
      if (decoded is! Map<String, dynamic>) {
        throw const FormatException('The RIQ root must be a JSON object.');
      }
      return _parseRoot(decoded);
    } on FormatException {
      rethrow;
    } catch (error) {
      throw FormatException('Malformed RIQ chart: $error');
    }
  }

  RhythmChart _parseRoot(Map<String, dynamic> root) {
    if (root['patterns'] case final List<dynamic> patterns) {
      if (patterns.length > 4096) {
        throw const FormatException('The chart contains too many sections.');
      }
      return _parseCompact(root, patterns);
    }
    final rawEntities = root['entities'];
    if (rawEntities is! List<dynamic>) {
      throw const FormatException('The RIQ contains no entity list.');
    }
    if (rawEntities.length > 100000) {
      throw const FormatException('The chart contains too many entities.');
    }
    final entities = rawEntities.cast<Map<String, dynamic>>().toList()
      ..sort((a, b) => _number(a['beat']).compareTo(_number(b['beat'])));

    final tempoPoints = (root['tempoChanges'] as List<dynamic>? ?? const [])
        .cast<Map<String, dynamic>>()
        .map(
          (entry) => TempoPoint(
            beat: _number(entry['beat']),
            bpm: _positiveNumber(
              entry['bpm'] ?? _data(entry)['tempo'],
              'tempoChanges.bpm',
            ),
          ),
        )
        .toList();
    if (tempoPoints.isEmpty) {
      final properties = root['properties'] as Map<String, dynamic>?;
      final archiveTempo = properties?['remixtempo'];
      if (archiveTempo == null) {
        throw const FormatException('The RIQ contains no tempo information.');
      }
      tempoPoints.add(
        TempoPoint(
          beat: 0,
          bpm: _positiveNumber(archiveTempo, 'properties.remixtempo'),
        ),
      );
    }

    final intervalEntities = entities
        .where(
          (entry) => entry['datamodel'] == 'rhythmTweezers/simple interval',
        )
        .toList();
    final hairEntities = entities
        .where(
          (entry) =>
              entry['datamodel'] == 'rhythmTweezers/short hair' ||
              entry['datamodel'] == 'rhythmTweezers/long hair',
        )
        .toList();

    var cueId = 0;
    final sections = <RhythmSection>[];
    for (
      var sectionIndex = 0;
      sectionIndex < intervalEntities.length;
      sectionIndex++
    ) {
      final interval = intervalEntities[sectionIndex];
      final start = _number(interval['beat']);
      final length = _positiveNumber(interval['length'], 'interval.length');
      final matching = hairEntities.where((entry) {
        final beat = _number(entry['beat']);
        return beat >= start && beat < start + length;
      }).toList();

      final hairs = <HairCue>[];
      for (var localIndex = 0; localIndex < matching.length; localIndex++) {
        final entry = matching[localIndex];
        final growBeat = _number(entry['beat']);
        final isLong = entry['datamodel'] == 'rhythmTweezers/long hair';
        hairs.add(
          HairCue(
            id: cueId++,
            sectionIndex: sectionIndex,
            localIndex: localIndex,
            growBeat: growBeat,
            targetBeat: growBeat + length,
            track: _number(_data(entry)['track']).round(),
            kind: isLong ? HairKind.long : HairKind.short,
            holdBeats: 0,
          ),
        );
      }

      sections.add(
        RhythmSection(
          index: sectionIndex,
          startBeat: start,
          patternLength: length,
          hairs: List.unmodifiable(hairs),
          vegetableType: _number(_data(interval)['type'] ?? 0).round(),
        ),
      );
    }

    if (sections.isEmpty) {
      throw const FormatException(
        'The RIQ contains no Rhythm Tweezers intervals.',
      );
    }

    final properties = root['properties'] as Map<String, dynamic>?;
    final tickBeats = root['tickBeats'] == null
        ? _inferTickBeats(sections)
        : _positiveNumber(root['tickBeats'], 'tickBeats');
    final longHoldBeats = root['longHoldBeats'] == null
        ? tickBeats * 2
        : _positiveNumber(root['longHoldBeats'], 'longHoldBeats');
    return RhythmChart(
      title: properties?['remixtitle'] as String? ?? 'Rhythm Tweezers',
      timeline: BeatTimeline(tempoPoints),
      sections: _withLongHoldBeats(sections, longHoldBeats),
      endBeat: sections.last.endBeat + 4,
      tickBeats: tickBeats,
    );
  }

  RhythmChart _parseCompact(
    Map<String, dynamic> root,
    List<dynamic> rawPatterns,
  ) {
    final audioStartBeat = _number(root['audioStartBeat'] ?? 0);
    if (!audioStartBeat.isFinite || audioStartBeat < 0) {
      throw const FormatException('audioStartBeat must be non-negative.');
    }
    final tempoPoints = _compactTempoPoints(
      root,
      audioStartBeat: audioStartBeat,
    );
    final firstSectionBeat = _number(root['firstSectionBeat']) - audioStartBeat;
    if (firstSectionBeat < 0) {
      throw const FormatException(
        'firstSectionBeat cannot precede audioStartBeat.',
      );
    }
    final sectionStride = _positiveNumber(
      root['sectionStride'],
      'sectionStride',
    );
    final patternLength = _positiveNumber(
      root['patternLength'],
      'patternLength',
    );
    final endTailBeats = _nonNegativeNumber(
      root['endTailBeats'] ?? 0,
      'endTailBeats',
    );
    final explicitTickBeats = root['tickBeats'] == null
        ? null
        : _positiveNumber(root['tickBeats'], 'tickBeats');
    final explicitLongHoldBeats = root['longHoldBeats'] == null
        ? null
        : _positiveNumber(root['longHoldBeats'], 'longHoldBeats');
    var cueId = 0;
    final sections = <RhythmSection>[];

    for (
      var sectionIndex = 0;
      sectionIndex < rawPatterns.length;
      sectionIndex++
    ) {
      final startBeat = firstSectionBeat + sectionIndex * sectionStride;
      final pattern = rawPatterns[sectionIndex] as List<dynamic>;
      if (pattern.length > 4096) {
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
        if (cueId >= 100000) {
          throw const FormatException('The chart contains too many hair cues.');
        }
        final localBeat = _nonNegativeNumber(entry[0], 'hair.offset');
        if (localBeat >= patternLength) {
          throw const FormatException(
            'A hair cue must be inside its section pattern.',
          );
        }
        final growBeat = startBeat + localBeat;
        final isLong = _number(entry[1]).round() == 3;
        hairs.add(
          HairCue(
            id: cueId++,
            sectionIndex: sectionIndex,
            localIndex: localIndex,
            growBeat: growBeat,
            targetBeat: growBeat + patternLength,
            track: 1,
            kind: isLong ? HairKind.long : HairKind.short,
            holdBeats: 0,
          ),
        );
      }
      sections.add(
        RhythmSection(
          index: sectionIndex,
          startBeat: startBeat,
          patternLength: patternLength,
          hairs: List.unmodifiable(hairs),
        ),
      );
    }

    if (sections.isEmpty) {
      throw const FormatException('The compact chart contains no sections.');
    }
    final tickBeats = explicitTickBeats ?? _inferTickBeats(sections);
    final longHoldBeats = explicitLongHoldBeats ?? tickBeats * 2;
    return RhythmChart(
      title: root['title'] as String? ?? 'Rhythm Tweezers',
      timeline: BeatTimeline(tempoPoints),
      sections: _withLongHoldBeats(sections, longHoldBeats),
      endBeat: sections.last.endBeat + endTailBeats,
      tickBeats: tickBeats,
    );
  }

  static List<RhythmSection> _withLongHoldBeats(
    List<RhythmSection> sections,
    double longHoldBeats,
  ) => List.unmodifiable(
    sections.map(
      (section) => RhythmSection(
        index: section.index,
        startBeat: section.startBeat,
        patternLength: section.patternLength,
        vegetableType: section.vegetableType,
        hairs: List.unmodifiable(
          section.hairs.map(
            (cue) => HairCue(
              id: cue.id,
              sectionIndex: cue.sectionIndex,
              localIndex: cue.localIndex,
              growBeat: cue.growBeat,
              targetBeat: cue.targetBeat,
              track: cue.track,
              kind: cue.kind,
              holdBeats: cue.isLong ? longHoldBeats : 0,
            ),
          ),
        ),
      ),
    ),
  );

  static List<TempoPoint> _compactTempoPoints(
    Map<String, dynamic> root, {
    required double audioStartBeat,
  }) {
    final rawChanges = root['tempoChanges'] as List<dynamic>?;
    final points = <TempoPoint>[];
    if (rawChanges != null) {
      for (final rawEntry in rawChanges.cast<Map<String, dynamic>>()) {
        points.add(
          TempoPoint(
            beat: _number(rawEntry['beat']),
            bpm: _positiveNumber(
              rawEntry['bpm'] ?? _data(rawEntry)['tempo'],
              'tempoChanges.bpm',
            ),
          ),
        );
      }
    } else if (root['bpm'] != null) {
      points.add(TempoPoint(beat: 0, bpm: _positiveNumber(root['bpm'], 'bpm')));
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
    return List.unmodifiable([
      TempoPoint(beat: 0, bpm: bpmAtAudioStart),
      for (final point in points)
        if (point.beat > audioStartBeat)
          TempoPoint(beat: point.beat - audioStartBeat, bpm: point.bpm),
    ]);
  }

  /// Finds the coarsest musical grid (up to 1/64 beat) that contains every
  /// section-local cue. Testing rational grids avoids decimal approximations
  /// such as 0.333333 collapsing the inferred tick to one microbeat.
  static double _inferTickBeats(List<RhythmSection> sections) {
    final values = <double>[];
    for (final section in sections) {
      values
        ..add(section.patternLength)
        ..addAll(section.hairs.map((cue) => cue.growBeat - section.startBeat));
    }
    for (var denominator = 1; denominator <= 64; denominator++) {
      final step = 1 / denominator;
      final allAligned = values.every((value) {
        final gridPosition = value / step;
        return (gridPosition - gridPosition.round()).abs() <= 0.00001;
      });
      if (allAligned) return step;
    }
    return 1 / 64;
  }

  static Map<String, dynamic> _data(Map<String, dynamic> entry) =>
      entry['dynamicData'] as Map<String, dynamic>? ?? const {};

  static double _number(Object? value) {
    final result = value is num
        ? value.toDouble()
        : double.tryParse(value.toString());
    if (result == null || !result.isFinite) {
      throw FormatException('Expected a finite number, got "$value".');
    }
    return result;
  }

  static double _positiveNumber(Object? value, String field) {
    final result = _number(value);
    if (!result.isFinite || result <= 0) {
      throw FormatException('$field must be a positive number.');
    }
    return result;
  }

  static double _nonNegativeNumber(Object? value, String field) {
    final result = _number(value);
    if (result < 0) {
      throw FormatException('$field must be non-negative.');
    }
    return result;
  }
}
