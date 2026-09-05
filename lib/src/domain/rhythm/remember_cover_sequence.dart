import 'dart:math' as math;

import 'rhythm_chart.dart';

enum RememberCoverMode { none, left, right, full }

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
    if (section.hairs.isEmpty) {
      result[section.index] = RememberCoverMode.none;
      continue;
    }
    if (clearSectionsRemaining > 0) {
      result[section.index] = RememberCoverMode.none;
      clearSectionsRemaining--;
      continue;
    }

    result[section.index] = useFullCover
        ? RememberCoverMode.full
        : generator.nextBool()
        ? RememberCoverMode.left
        : RememberCoverMode.right;
    useFullCover = !useFullCover;
    clearSectionsRemaining = 1 + generator.nextInt(3);
  }

  return Map.unmodifiable(result);
}
