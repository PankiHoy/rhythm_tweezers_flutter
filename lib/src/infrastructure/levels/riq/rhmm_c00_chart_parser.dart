import 'dart:typed_data';

import '../../../features/levels/domain/rhythm_chart.dart';

/// Reads a packed Rhythm Heaven Megamix C00 container directly.
///
/// The parser does not use a manually authored BPM or song offset. It locates
/// the replaced Tickflow entry and tempo table, finds the actual music-play
/// command, and measures every Rhythm Tweezers section relative to that point.
final class RhmmC00ChartParser {
  const RhmmC00ChartParser();

  static const _gameTableEntries = 106;
  static const _gameTableStride = 52;
  static const _tempoTableOffset = 0x1588;
  static const _tempoTableEntries = 0x1DD;
  static const _tempoTableStride = 16;
  static const _packedDataStart = 0x35D8;
  static const _pointerTag = 0x0C000000;
  static const _pointerMask = 0xFF000000;
  static const _offsetMask = 0x00FFFFFF;
  static const _tickflowTicksPerBeat = 48.0;
  static const _maxSections = 4096;
  static const _maxHairCues = 100000;

  RhythmChart parse(Uint8List bytes) {
    if (bytes.lengthInBytes <= _packedDataStart) {
      throw const FormatException('C00 container is too short.');
    }
    final data = ByteData.sublistView(bytes);
    final boundaries = _packedBoundaries(data);
    final games = <_ParsedGame>[];

    for (var index = 0; index < _gameTableEntries; index++) {
      final tableOffset = index * _gameTableStride;
      final start = _packedOffset(data, tableOffset + 4);
      if (start == null) continue;
      final parsed = _parseGame(data, start);
      if (parsed.sections.isNotEmpty) games.add(parsed);
    }
    if (games.isEmpty) {
      throw const FormatException(
        'C00 contains no packed Rhythm Tweezers chart.',
      );
    }
    games.sort((left, right) {
      final bySections = right.sections.length.compareTo(left.sections.length);
      if (bySections != 0) return bySections;
      return right.noteCount.compareTo(left.noteCount);
    });
    final game = games.first;
    final tempo = _selectTempo(data, boundaries, game.musicIds);
    return _buildChart(game, tempo);
  }

  static _ParsedGame _parseGame(ByteData data, int start) {
    var position = start;
    var branchDepth = 0;
    var rawBeat = 0.0;
    double? audioStartBeat;
    double? stopBeat;
    final musicIds = <int>{};
    final sections = <_SectionDraft>[];
    _SectionDraft? currentSection;
    var cueCount = 0;

    while (position + 4 <= data.lengthInBytes) {
      final operationOffset = position;
      final operation = data.getUint32(position, Endian.little);
      position += 4;
      final opcode = operation & 0x3FF;
      final argumentCount = (operation >> 10) & 0xF;
      final special = operation >> 14;
      final argumentBytes = argumentCount * 4;
      if (position + argumentBytes > data.lengthInBytes) break;
      final arguments = <int>[
        for (var index = 0; index < argumentCount; index++)
          data.getUint32(position + index * 4, Endian.little),
      ];
      position += argumentBytes;

      if (opcode == 0x18 || opcode == 0x1D) {
        branchDepth = branchDepth > 0 ? branchDepth - 1 : 0;
      }
      if (opcode == 0x0E && branchDepth == 0) {
        rawBeat += special / _tickflowTicksPerBeat;
      }

      if ((opcode == 0x23 || opcode == 0x4F || opcode == 0x53) &&
          arguments.isNotEmpty) {
        musicIds.add(arguments.first);
      }
      if ((opcode == 0x51 || opcode == 0x55) && audioStartBeat == null) {
        audioStartBeat = rawBeat;
      }

      if (audioStartBeat != null && opcode == 0x101 && branchDepth == 0) {
        if (sections.length >= _maxSections) {
          throw const FormatException('C00 contains too many sections.');
        }
        currentSection = _SectionDraft(rawBeat - audioStartBeat);
        sections.add(currentSection);
      } else if (currentSection != null &&
          opcode == 0x100 &&
          arguments.length == 1 &&
          branchDepth == 0) {
        if (cueCount >= _maxHairCues) {
          throw const FormatException('C00 contains too many hair cues.');
        }
        currentSection.events.add(
          _HairDraft(beat: rawBeat - audioStartBeat!, rawKind: arguments.first),
        );
        cueCount++;
      }

      if (opcode == 0x08 && branchDepth == 0 && sections.isNotEmpty) {
        stopBeat = rawBeat - audioStartBeat!;
        break;
      }
      if (opcode == 0x16 || opcode == 0x19) branchDepth++;

      // Strings at the end of packed Tickflow are not terminated by an opcode.
      // A valid gameplay stream always reaches its top-level stop first.
      if (position <= operationOffset) break;
    }

    return _ParsedGame(
      sections: sections,
      musicIds: musicIds,
      stopBeat: stopBeat,
    );
  }

  static _ParsedTempo _selectTempo(
    ByteData data,
    List<int> boundaries,
    Set<int> musicIds,
  ) {
    final candidates = <_ParsedTempo>[];
    for (var index = 0; index < _tempoTableEntries; index++) {
      final tableOffset = _tempoTableOffset + index * _tempoTableStride;
      final pointer = _packedOffset(data, tableOffset + 12);
      if (pointer == null) continue;
      final ids = {
        data.getUint32(tableOffset, Endian.little),
        data.getUint32(tableOffset + 4, Endian.little),
      }..remove(0xFFFFFFFF);
      final end = boundaries.firstWhere(
        (boundary) => boundary > pointer,
        orElse: () => data.lengthInBytes,
      );
      final points = _readTempoPoints(data, pointer, end);
      if (points.isNotEmpty) {
        candidates.add(_ParsedTempo(ids: ids, points: points));
      }
    }
    if (candidates.isEmpty) {
      throw const FormatException('C00 contains no packed tempo map.');
    }
    for (final candidate in candidates) {
      if (candidate.ids.any(musicIds.contains)) return candidate;
    }
    if (candidates.length == 1) return candidates.single;
    throw const FormatException(
      'C00 contains several tempo maps and none matches the chart music ID.',
    );
  }

  static List<TempoPoint> _readTempoPoints(ByteData data, int start, int end) {
    final result = <TempoPoint>[];
    var beat = 0.0;
    for (var position = start; position + 12 <= end; position += 12) {
      final beatSpan = data.getFloat32(position, Endian.little);
      final sampleTicks = data.getUint32(position + 4, Endian.little);
      if (!beatSpan.isFinite || beatSpan <= 0 || sampleTicks == 0) break;
      final bpm = 60 * beatSpan * 32000 / sampleTicks;
      if (!bpm.isFinite || bpm <= 0 || bpm > 1000) break;
      result.add(TempoPoint(beat: beat, bpm: bpm));
      beat += beatSpan;
    }
    return List.unmodifiable(result);
  }

  static RhythmChart _buildChart(_ParsedGame game, _ParsedTempo tempo) {
    if (game.sections.length < 2) {
      throw const FormatException(
        'A Rhythm Tweezers chart needs at least two sections.',
      );
    }
    final strides = <double>[
      for (var index = 1; index < game.sections.length; index++)
        game.sections[index].startBeat - game.sections[index - 1].startBeat,
    ]..sort();
    final sectionStride = strides[strides.length ~/ 2];
    if (!sectionStride.isFinite || sectionStride <= 0) {
      throw const FormatException('Invalid section spacing in Tickflow.');
    }
    final patternLength = sectionStride / 2;
    final localOffsets = <double>[];
    for (final section in game.sections) {
      for (final event in section.events) {
        final localBeat = event.beat - section.startBeat;
        if (localBeat >= -0.000001 && localBeat < patternLength - 0.000001) {
          localOffsets.add(localBeat.clamp(0, patternLength));
        }
      }
    }
    final tickBeats = _inferTickBeats(localOffsets, patternLength);
    var cueId = 0;
    final sections = <RhythmSection>[];
    for (
      var sectionIndex = 0;
      sectionIndex < game.sections.length;
      sectionIndex++
    ) {
      final draft = game.sections[sectionIndex];
      final hairs = <HairCue>[];
      for (final event in draft.events) {
        final localBeat = event.beat - draft.startBeat;
        if (localBeat < -0.000001 || localBeat >= patternLength - 0.000001) {
          continue;
        }
        final growBeat = draft.startBeat + localBeat.clamp(0, patternLength);
        final isLong = event.rawKind == 3;
        hairs.add(
          HairCue(
            id: cueId++,
            sectionIndex: sectionIndex,
            localIndex: hairs.length,
            growBeat: growBeat,
            targetBeat: growBeat + patternLength,
            track: 1,
            kind: isLong ? HairKind.long : HairKind.short,
            holdBeats: isLong ? tickBeats * 2 : 0,
          ),
        );
      }
      sections.add(
        RhythmSection(
          index: sectionIndex,
          startBeat: draft.startBeat,
          patternLength: patternLength,
          hairs: List.unmodifiable(hairs),
        ),
      );
    }
    final naturalEnd = sections.last.endBeat;
    final endBeat = game.stopBeat == null || game.stopBeat! < naturalEnd
        ? naturalEnd
        : game.stopBeat!;
    return RhythmChart(
      title: 'Rhythm Tweezers',
      timeline: BeatTimeline(tempo.points),
      sections: List.unmodifiable(sections),
      endBeat: endBeat,
      tickBeats: tickBeats,
    );
  }

  static double _inferTickBeats(List<double> offsets, double patternLength) {
    final values = [patternLength, ...offsets];
    for (var denominator = 1; denominator <= 64; denominator++) {
      final step = 1 / denominator;
      if (values.every((value) {
        final grid = value / step;
        return (grid - grid.round()).abs() <= 0.00001;
      })) {
        return step;
      }
    }
    return 1 / 64;
  }

  static List<int> _packedBoundaries(ByteData data) {
    final result = <int>{data.lengthInBytes};
    for (var offset = 0; offset + 4 <= _packedDataStart; offset += 4) {
      final pointer = _packedOffset(data, offset);
      if (pointer != null) result.add(pointer);
    }
    return result.toList()..sort();
  }

  static int? _packedOffset(ByteData data, int offset) {
    if (offset < 0 || offset + 4 > data.lengthInBytes) return null;
    final pointer = data.getUint32(offset, Endian.little);
    if ((pointer & _pointerMask) != _pointerTag) return null;
    final packedOffset = pointer & _offsetMask;
    if (packedOffset < _packedDataStart || packedOffset >= data.lengthInBytes) {
      return null;
    }
    return packedOffset;
  }
}

final class _ParsedGame {
  const _ParsedGame({
    required this.sections,
    required this.musicIds,
    required this.stopBeat,
  });

  final List<_SectionDraft> sections;
  final Set<int> musicIds;
  final double? stopBeat;

  int get noteCount =>
      sections.fold(0, (sum, item) => sum + item.events.length);
}

final class _SectionDraft {
  _SectionDraft(this.startBeat);

  final double startBeat;
  final List<_HairDraft> events = [];
}

final class _HairDraft {
  const _HairDraft({required this.beat, required this.rawKind});

  final double beat;
  final int rawKind;
}

final class _ParsedTempo {
  const _ParsedTempo({required this.ids, required this.points});

  final Set<int> ids;
  final List<TempoPoint> points;
}
