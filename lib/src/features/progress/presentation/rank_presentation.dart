import 'dart:ui';

import '../../../core/branding/app_brand.dart';
import '../../../core/ui/theme/rhythm_theme.dart';
import '../domain/level_result.dart';

/// Player-facing name of a rank; a perfect run outranks every tier.
String rankLabel(
  RankLabels labels,
  PerformanceRank rank, {
  required bool perfect,
}) {
  if (perfect) return labels.perfect;
  return switch (rank) {
    PerformanceRank.tryAgain => labels.tryAgain,
    PerformanceRank.ok => labels.ok,
    PerformanceRank.superb => labels.superb,
  };
}

/// Colour a rank is stamped and listed in.
Color rankColor(
  RhythmPalette palette,
  PerformanceRank rank, {
  required bool perfect,
}) {
  if (perfect) return palette.rankPerfect;
  return switch (rank) {
    PerformanceRank.tryAgain => palette.rankTryAgain,
    PerformanceRank.ok => palette.rankOk,
    PerformanceRank.superb => palette.rankSuperb,
  };
}
