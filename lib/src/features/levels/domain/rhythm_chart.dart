final class TempoPoint {
  const TempoPoint({required this.beat, required this.bpm});

  final double beat;
  final double bpm;
}

enum HairKind { short, long }

/// Converts between beat-space and wall-clock time without frame accumulation.
final class BeatTimeline {
  BeatTimeline(
    Iterable<TempoPoint> points, {
    this.audioStartOffset = Duration.zero,
  }) : points = List.unmodifiable(
         (points.toList()..sort((a, b) => a.beat.compareTo(b.beat))),
       ) {
    if (this.points.isEmpty || this.points.any((point) => point.bpm <= 0)) {
      throw ArgumentError('At least one positive tempo point is required.');
    }
    if (this.points.any(
      (point) => !point.beat.isFinite || !point.bpm.isFinite,
    )) {
      throw ArgumentError('Tempo points must contain finite values.');
    }
    if (this.points.first.beat != 0) {
      throw ArgumentError('The tempo map must start at beat zero.');
    }
    for (var index = 1; index < this.points.length; index++) {
      if (this.points[index].beat <= this.points[index - 1].beat) {
        throw ArgumentError('Tempo point beats must be unique.');
      }
    }

    var seconds = 0.0;
    _secondsAtPoints = List.unmodifiable([
      seconds,
      for (var index = 1; index < this.points.length; index++)
        seconds +=
            (this.points[index].beat - this.points[index - 1].beat) *
            60 /
            this.points[index - 1].bpm,
    ]);
  }

  final List<TempoPoint> points;

  /// Wall-clock time from the beginning of the audio file to chart beat zero.
  final Duration audioStartOffset;
  late final List<double> _secondsAtPoints;

  double bpmAtBeat(double beat) => points[_pointIndexAtBeat(beat)].bpm;

  /// The shortest wall-clock duration occupied by [beatSpan] anywhere in the
  /// tempo map. One-shot audio uses this native clip boundary so an authored
  /// tick cannot bleed into the following tick after a tempo change.
  Duration shortestDurationForBeatSpan(double beatSpan) {
    if (!beatSpan.isFinite || beatSpan <= 0) {
      throw ArgumentError.value(beatSpan, 'beatSpan', 'Must be positive.');
    }
    final fastestBpm = points
        .map((point) => point.bpm)
        .reduce((left, right) => left > right ? left : right);
    return Duration(
      microseconds:
          (beatSpan * 60 * Duration.microsecondsPerSecond / fastestBpm).round(),
    );
  }

  Duration durationAtBeat(double beat) => Duration(
    microseconds: (secondsAtBeat(beat) * Duration.microsecondsPerSecond)
        .round(),
  );

  double secondsAtBeat(double beat) {
    final index = _pointIndexAtBeat(beat);
    final point = points[index];
    return audioStartOffset.inMicroseconds / Duration.microsecondsPerSecond +
        _secondsAtPoints[index] +
        (beat - point.beat) * 60 / point.bpm;
  }

  double beatAt(Duration duration) {
    final seconds =
        duration.inMicroseconds / Duration.microsecondsPerSecond -
        audioStartOffset.inMicroseconds / Duration.microsecondsPerSecond;
    var low = 0;
    var high = _secondsAtPoints.length - 1;
    while (low < high) {
      final middle = low + ((high - low + 1) >> 1);
      if (_secondsAtPoints[middle] <= seconds) {
        low = middle;
      } else {
        high = middle - 1;
      }
    }
    final point = points[low];
    return point.beat + (seconds - _secondsAtPoints[low]) * point.bpm / 60;
  }

  int _pointIndexAtBeat(double beat) {
    var low = 0;
    var high = points.length - 1;
    while (low < high) {
      final middle = low + ((high - low + 1) >> 1);
      if (points[middle].beat <= beat) {
        low = middle;
      } else {
        high = middle - 1;
      }
    }
    return low;
  }
}

final class HairCue {
  const HairCue({
    required this.id,
    required this.sectionIndex,
    required this.localIndex,
    required this.growBeat,
    required this.targetBeat,
    required this.track,
    this.kind = HairKind.short,
    this.holdBeats = 0,
  }) : assert(id >= 0),
       assert(sectionIndex >= 0),
       assert(localIndex >= 0),
       assert(holdBeats >= 0);

  final int id;
  final int sectionIndex;
  final int localIndex;
  final double growBeat;
  final double targetBeat;
  final int track;
  final HairKind kind;
  final double holdBeats;

  bool get isLong => kind == HairKind.long;
  double get releaseBeat => targetBeat + holdBeats;
}

final class RhythmSection {
  RhythmSection({
    required this.index,
    required this.startBeat,
    required this.patternLength,
    required Iterable<HairCue> hairs,
    this.vegetableType = 0,
    double? completionCueBeat,
  }) : hairs = List.unmodifiable(hairs),
       _completionCueBeat = completionCueBeat {
    if (index < 0 ||
        !startBeat.isFinite ||
        !patternLength.isFinite ||
        patternLength <= 0) {
      throw ArgumentError('Section timing and identity must be valid.');
    }
    for (final cue in this.hairs) {
      if (cue.sectionIndex != index ||
          !cue.growBeat.isFinite ||
          !cue.targetBeat.isFinite ||
          cue.growBeat < startBeat ||
          cue.growBeat >= responseStartBeat ||
          cue.targetBeat < responseStartBeat ||
          cue.targetBeat >= endBeat) {
        throw ArgumentError('Hair cues must belong to their section pattern.');
      }
    }
    final authoredCue = completionCueBeat;
    if (authoredCue != null &&
        (!authoredCue.isFinite ||
            authoredCue < startBeat ||
            authoredCue >= endBeat)) {
      throw ArgumentError(
        'The section completion cue must be inside its section.',
      );
    }
  }

  final int index;
  final double startBeat;
  final double patternLength;
  final List<HairCue> hairs;
  final int vegetableType;
  final double? _completionCueBeat;

  double get responseStartBeat => startBeat + patternLength;
  double get endBeat => startBeat + patternLength * 2;

  /// Authored section-end audio cue, when supplied by the chart.
  ///
  /// Older chart formats do not carry this event, so they retain the
  /// historical visual fallback near the end of the response window.
  double get completionCueBeat => _completionCueBeat ?? endBeat - 0.65;

  double? get authoredCompletionCueBeat => _completionCueBeat;

  double get visualTravelBeats => patternLength > 1 ? patternLength - 1 : 1;

  double visualProgressForCue(HairCue cue) =>
      ((cue.growBeat - startBeat) / visualTravelBeats).clamp(0.0, 1.0);

  double visualProgressAtBeat(double beat) =>
      (beat - responseStartBeat) / visualTravelBeats;

  bool contains(double beat) => beat >= startBeat && beat < endBeat;
}

final class RhythmChart {
  RhythmChart({
    required this.title,
    required this.timeline,
    required Iterable<RhythmSection> sections,
    required this.endBeat,
    this.tickBeats = 1,
  }) : sections = List.unmodifiable(sections) {
    if (!endBeat.isFinite || !tickBeats.isFinite || tickBeats <= 0) {
      throw ArgumentError('Chart timing values must be finite and positive.');
    }
    for (var index = 0; index < this.sections.length; index++) {
      final section = this.sections[index];
      if (index > 0 &&
          section.startBeat <= this.sections[index - 1].startBeat) {
        throw ArgumentError('Chart section starts must be strictly ordered.');
      }
    }
    if (this.sections.isNotEmpty && endBeat < this.sections.last.endBeat) {
      throw ArgumentError('Chart end cannot precede the final section.');
    }
  }

  final String title;
  final BeatTimeline timeline;
  final List<RhythmSection> sections;
  final double endBeat;
  final double tickBeats;

  late final List<HairCue> _hairs = List.unmodifiable([
    for (final section in sections) ...section.hairs,
  ]);

  List<HairCue> get hairs => _hairs;

  /// Beat after which nothing is left to play: the last vegetable has left
  /// and every curly hair has been released. Musical outro may follow it.
  late final double performanceEndBeat =
      [
            if (sections.isNotEmpty) sections.last.endBeat,
            for (final cue in hairs) cue.releaseBeat,
          ]
          .fold(0.0, (latest, beat) => beat > latest ? beat : latest)
          .clamp(0.0, endBeat);
  int get noteCount => hairs.length;
  Duration get duration => timeline.durationAtBeat(endBeat);
  Duration get shortestTickDuration =>
      timeline.shortestDurationForBeatSpan(tickBeats);

  RhythmSection? sectionAt(double beat) {
    var low = 0;
    var high = sections.length - 1;
    while (low <= high) {
      final middle = low + ((high - low) >> 1);
      final section = sections[middle];
      if (beat < section.startBeat) {
        high = middle - 1;
      } else if (beat >= section.endBeat) {
        low = middle + 1;
      } else {
        return section;
      }
    }
    return null;
  }
}
