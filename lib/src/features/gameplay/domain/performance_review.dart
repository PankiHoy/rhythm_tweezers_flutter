import '../../levels/domain/rhythm_chart.dart';
import '../../progress/domain/level_result.dart';
import 'game_session.dart';

/// Judge commentary keys. Copy lives in the brand layer so wording can be
/// localized or replaced without touching scoring.
enum ReviewRemark {
  flawless,
  shortHairsSteady,
  shortHairsShaky,
  curlyHairsStrong,
  curlyHairsWeak,
  memoryStrong,
  memoryWeak,
  finaleStrong,
  finaleWeak,
  overallSolid,
  overallRough,
}

/// Score, rank, and commentary for one completed play-through.
///
/// A perfect pluck is worth two points, a near pluck one, and a miss none.
/// The 0–100 score is floored so only an all-perfect run can reach 100.
final class PerformanceReview {
  const PerformanceReview._({
    required this.result,
    required this.remarks,
    required this.perfectCount,
    required this.nearCount,
    required this.missCount,
  });

  factory PerformanceReview.evaluate({
    required RhythmChart chart,
    required GameSessionView session,
    Set<int> coveredSections = const {},
  }) {
    final total = _Tally();
    final short = _Tally();
    final curly = _Tally();
    final memory = _Tally();
    final finale = _Tally();
    final finaleStart =
        chart.sections.length - (chart.sections.length / 4).ceil();

    for (var index = 0; index < chart.sections.length; index++) {
      final section = chart.sections[index];
      final inMemory = coveredSections.contains(section.index);
      final inFinale = index >= finaleStart;
      for (final cue in section.hairs) {
        final grade = session.runtimeFor(cue).grade ?? TimingGrade.miss;
        total.add(grade);
        (cue.isLong ? curly : short).add(grade);
        if (inMemory) memory.add(grade);
        if (inFinale) finale.add(grade);
      }
    }

    final score = total.count == 0
        ? 0
        : (LevelResult.maxScore * total.points / (2 * total.count)).floor();
    final isPerfect = total.count > 0 && total.perfect == total.count;
    return PerformanceReview._(
      result: LevelResult(score: score, isPerfect: isPerfect),
      remarks: List.unmodifiable(
        _remarksFor(
          isPerfect: isPerfect,
          score: score,
          short: short,
          curly: curly,
          memory: memory,
          finale: finale,
        ),
      ),
      perfectCount: total.perfect,
      nearCount: total.near,
      missCount: total.count - total.perfect - total.near,
    );
  }

  static const maxRemarks = 3;
  static const _strongAccuracy = 0.9;
  static const _weakAccuracy = 0.7;

  final LevelResult result;
  final List<ReviewRemark> remarks;
  final int perfectCount;
  final int nearCount;
  final int missCount;

  static List<ReviewRemark> _remarksFor({
    required bool isPerfect,
    required int score,
    required _Tally short,
    required _Tally curly,
    required _Tally memory,
    required _Tally finale,
  }) {
    final categories = [
      (short, ReviewRemark.shortHairsSteady, ReviewRemark.shortHairsShaky),
      (curly, ReviewRemark.curlyHairsStrong, ReviewRemark.curlyHairsWeak),
      (memory, ReviewRemark.memoryStrong, ReviewRemark.memoryWeak),
      (finale, ReviewRemark.finaleStrong, ReviewRemark.finaleWeak),
    ];
    final strengths = <ReviewRemark>[];
    final weaknesses = <ReviewRemark>[];
    for (final (tally, strong, weak) in categories) {
      if (tally.count == 0) continue;
      final accuracy = tally.accuracy;
      if (accuracy >= _strongAccuracy) {
        strengths.add(strong);
      } else if (accuracy < _weakAccuracy) {
        weaknesses.add(weak);
      }
    }

    if (isPerfect) {
      return [...strengths.take(maxRemarks - 1), ReviewRemark.flawless];
    }
    final remarks = [
      ...strengths.take(weaknesses.isEmpty ? maxRemarks : 1),
      ...weaknesses,
    ].take(maxRemarks).toList();
    if (remarks.isEmpty) {
      remarks.add(
        LevelResult.rankForScore(score) == PerformanceRank.tryAgain
            ? ReviewRemark.overallRough
            : ReviewRemark.overallSolid,
      );
    }
    return remarks;
  }
}

final class _Tally {
  int count = 0;
  int perfect = 0;
  int near = 0;

  int get points => perfect * 2 + near;
  double get accuracy => count == 0 ? 0 : points / (2 * count);

  void add(TimingGrade grade) {
    count++;
    switch (grade) {
      case TimingGrade.perfect:
        perfect++;
      case TimingGrade.near:
        near++;
      case TimingGrade.miss:
        break;
    }
  }
}
