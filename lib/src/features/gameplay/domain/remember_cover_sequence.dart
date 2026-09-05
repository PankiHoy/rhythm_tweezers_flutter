import 'dart:math' as math;

import '../../levels/domain/rhythm_chart.dart';

enum RememberCoverMode { none, left, right, full }

const _minimumCoveredHalfHairCount = 3;

/// Builds the fallback memory challenge once per run when the chart has no
/// authored Remember events. Covered sections are always separated by one to
/// three visible sections, and full/partial covers alternate for variety.
Map<int, RememberCoverMode> buildRememberCoverSequence(
  RhythmChart chart, {
  math.Random? random,
}) {
  final generator = random ?? math.Random();
  final result = <int, RememberCoverMode>{};
  var clearSectionsRemaining = 2 + generator.nextInt(2);
  var useFullCover = generator.nextBool();

  for (final section in chart.sections) {
    final availability = _RememberCoverAvailability.fromSection(section);
    if (!availability.hasCoverableHalf) {
      result[section.index] = RememberCoverMode.none;
      continue;
    }
    if (clearSectionsRemaining > 0) {
      result[section.index] = RememberCoverMode.none;
      clearSectionsRemaining--;
      continue;
    }

    if (availability.canCoverBoth) {
      result[section.index] = useFullCover
          ? RememberCoverMode.full
          : generator.nextBool()
          ? RememberCoverMode.left
          : RememberCoverMode.right;
      useFullCover = !useFullCover;
    } else {
      result[section.index] = availability.canCoverLeft
          ? RememberCoverMode.left
          : RememberCoverMode.right;
    }
    clearSectionsRemaining = 1 + generator.nextInt(3);
  }

  return Map.unmodifiable(result);
}

final class _RememberCoverAvailability {
  const _RememberCoverAvailability({
    required this.canCoverLeft,
    required this.canCoverRight,
  });

  factory _RememberCoverAvailability.fromSection(RhythmSection section) {
    var leftHairCount = 0;
    var rightHairCount = 0;
    for (final cue in section.hairs) {
      if (section.visualProgressForCue(cue) < 0.5) {
        leftHairCount++;
      } else {
        rightHairCount++;
      }
    }
    return _RememberCoverAvailability(
      canCoverLeft: leftHairCount >= _minimumCoveredHalfHairCount,
      canCoverRight: rightHairCount >= _minimumCoveredHalfHairCount,
    );
  }

  final bool canCoverLeft;
  final bool canCoverRight;

  bool get hasCoverableHalf => canCoverLeft || canCoverRight;
  bool get canCoverBoth => canCoverLeft && canCoverRight;
}
