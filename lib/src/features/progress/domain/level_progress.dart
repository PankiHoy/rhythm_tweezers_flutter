import '../../levels/domain/game_mode.dart';
import '../../levels/domain/level_catalog.dart';
import '../../levels/domain/level_id.dart';
import 'level_result.dart';

/// Best-ever achievements for one level in one mode. Values only improve.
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

/// Immutable progress for every level and mode the player has finished at
/// least once. Modes never share results: a Hard clear does not count as a
/// Normal one.
final class ProgressSnapshot implements LevelCompletionLookup {
  ProgressSnapshot(Map<GameMode, Map<LevelId, LevelProgress>> modes)
    : modes = Map.unmodifiable({
        for (final MapEntry(:key, :value) in modes.entries)
          if (value.isNotEmpty)
            key: Map<LevelId, LevelProgress>.unmodifiable(value),
      });

  static final empty = ProgressSnapshot(const {});

  final Map<GameMode, Map<LevelId, LevelProgress>> modes;

  bool get isEmpty => modes.isEmpty;

  LevelProgress? of(LevelId id, GameMode mode) => modes[mode]?[id];

  ProgressSnapshot withResult(
    LevelId id,
    LevelResult result, {
    required GameMode mode,
  }) {
    final levels = modes[mode] ?? const {};
    final previous = levels[id];
    return ProgressSnapshot({
      ...modes,
      mode: {
        ...levels,
        id: previous == null
            ? LevelProgress.first(result)
            : previous.merge(result),
      },
    });
  }

  @override
  bool hasCleared(LevelId id, GameMode mode) => of(id, mode)?.cleared ?? false;

  @override
  bool hasPerfectClear(LevelId id, GameMode mode) =>
      of(id, mode)?.perfectCleared ?? false;
}
