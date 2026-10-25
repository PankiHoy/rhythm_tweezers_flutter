import '../../levels/domain/level_catalog.dart';
import '../../levels/domain/level_id.dart';
import 'level_result.dart';

/// Best-ever achievements for one level. Values only ever improve.
final class LevelProgress {
  const LevelProgress({
    required this.bestScore,
    required this.bestRank,
    required this.perfectCleared,
    required this.plays,
  });

  factory LevelProgress.first(LevelResult result) => LevelProgress(
    bestScore: result.score,
    bestRank: result.rank,
    perfectCleared: result.isPerfect,
    plays: 1,
  );

  final int bestScore;
  final PerformanceRank bestRank;
  final bool perfectCleared;
  final int plays;

  bool get cleared => bestRank != PerformanceRank.tryAgain;

  LevelProgress merge(LevelResult result) => LevelProgress(
    bestScore: result.score > bestScore ? result.score : bestScore,
    bestRank: result.rank.index > bestRank.index ? result.rank : bestRank,
    perfectCleared: perfectCleared || result.isPerfect,
    plays: plays + 1,
  );

  @override
  bool operator ==(Object other) =>
      other is LevelProgress &&
      other.bestScore == bestScore &&
      other.bestRank == bestRank &&
      other.perfectCleared == perfectCleared &&
      other.plays == plays;

  @override
  int get hashCode => Object.hash(bestScore, bestRank, perfectCleared, plays);
}

/// Immutable progress for every level the player has finished at least once.
final class ProgressSnapshot implements LevelCompletionLookup {
  ProgressSnapshot(Map<LevelId, LevelProgress> levels)
    : levels = Map.unmodifiable(levels);

  static final empty = ProgressSnapshot(const {});

  final Map<LevelId, LevelProgress> levels;

  LevelProgress? operator [](LevelId id) => levels[id];

  ProgressSnapshot withResult(LevelId id, LevelResult result) {
    final previous = levels[id];
    return ProgressSnapshot({
      ...levels,
      id: previous == null
          ? LevelProgress.first(result)
          : previous.merge(result),
    });
  }

  @override
  bool hasCleared(LevelId id) => levels[id]?.cleared ?? false;

  @override
  bool hasPerfectClear(LevelId id) => levels[id]?.perfectCleared ?? false;
}
