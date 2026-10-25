import '../../../levels/domain/rhythm_chart.dart';

/// Per-chart lookups the stage needs every frame, compiled once.
final class StageSectionLayout {
  StageSectionLayout(this.chart) {
    final sections = chart.sections;
    for (var position = 0; position < sections.length; position++) {
      final section = sections[position];
      _skins[section.index] = position % vegetableSkinCount;
      if (position + 1 < sections.length) {
        _nextSections[section.index] = sections[position + 1];
      }
      final lastCue = _lastCueOf(section);
      if (lastCue != null) _lastCueIds[section.index] = lastCue.id;
    }
  }

  /// Vegetables cycle through this many body skins.
  static const vegetableSkinCount = 3;

  final RhythmChart chart;
  final Map<int, int> _skins = {};
  final Map<int, RhythmSection> _nextSections = {};
  final Map<int, int> _lastCueIds = {};

  int skinFor(int sectionIndex) => _skins[sectionIndex] ?? 0;

  RhythmSection? nextAfter(RhythmSection section) =>
      _nextSections[section.index];

  bool isLastCueOfSection(HairCue cue) =>
      cue.id == _lastCueIds[cue.sectionIndex];

  /// Position in [RhythmChart.sections] of the vegetable on the workspace at
  /// [beat]: the latest section that has started, or the first one before
  /// the song reaches it. Null only for a chart without sections.
  int? workspaceIndexAt(double beat) {
    final sections = chart.sections;
    if (sections.isEmpty) return null;
    if (beat < sections.first.startBeat) return 0;

    var low = 0;
    var high = sections.length - 1;
    while (low < high) {
      final middle = low + ((high - low + 1) >> 1);
      if (sections[middle].startBeat <= beat) {
        low = middle;
      } else {
        high = middle - 1;
      }
    }
    return low;
  }

  static HairCue? _lastCueOf(RhythmSection section) {
    HairCue? last;
    for (final candidate in section.hairs) {
      if (last == null ||
          candidate.targetBeat > last.targetBeat ||
          (candidate.targetBeat == last.targetBeat &&
              candidate.localIndex > last.localIndex)) {
        last = candidate;
      }
    }
    return last;
  }
}
