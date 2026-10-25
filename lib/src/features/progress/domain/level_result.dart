/// Final judgement tiers, ordered from worst to best.
enum PerformanceRank { tryAgain, ok, superb }

/// Outcome of one completed play-through.
final class LevelResult {
  LevelResult({required this.score, required this.isPerfect})
    : rank = rankForScore(score) {
    if (score < 0 || score > maxScore) {
      throw RangeError.range(score, 0, maxScore, 'score');
    }
  }

  static const maxScore = 100;
  static const okThreshold = 60;
  static const superbThreshold = 80;

  /// Score on a 0–100 scale.
  final int score;
  final PerformanceRank rank;

  /// Every hair was plucked on the perfect window.
  final bool isPerfect;

  static PerformanceRank rankForScore(int score) {
    if (score >= superbThreshold) return PerformanceRank.superb;
    if (score >= okThreshold) return PerformanceRank.ok;
    return PerformanceRank.tryAgain;
  }

  @override
  bool operator ==(Object other) =>
      other is LevelResult &&
      other.score == score &&
      other.isPerfect == isPerfect;

  @override
  int get hashCode => Object.hash(score, isPerfect);
}
