import 'dart:math' as math;

import '../../levels/domain/rhythm_chart.dart';
import '../domain/cue_tone_sequence.dart';
import '../domain/game_session.dart';
import '../domain/performance_review.dart';
import '../domain/remember_cover_sequence.dart';

/// Rule state of one play-through.
///
/// A run is built once per (re)start and thrown away afterwards, so nothing
/// from an earlier attempt can leak into the next one.
final class GameplayRun {
  GameplayRun(
    this.chart, {
    required math.Random random,
    TimingWindows windows = const TimingWindows(),
  }) : session = GameSession(chart, windows: windows),
       coverModes = buildRememberCoverSequence(chart, random: random),
       _cueTones = buildCueToneSequence(chart),
       // Late hits on the final hair are still judged before the celebration.
       performanceEnd =
           chart.timeline.durationAtBeat(chart.performanceEndBeat) +
           windows.near;

  final RhythmChart chart;
  final GameSession session;

  /// Remember cover per section index, fixed for the whole run.
  final Map<int, RememberCoverMode> coverModes;
  final Map<int, int> _cueTones;

  /// Position after which nothing is left to play or judge.
  final Duration performanceEnd;

  int toneFor(HairCue cue) => _cueTones[cue.id] ?? 0;

  bool isOverAt(Duration position, double beat) =>
      position >= performanceEnd || beat >= chart.endBeat;

  /// Resolves whatever is still open and judges the whole run.
  PerformanceReview finish(Duration position) {
    session.finish(position);
    return PerformanceReview.evaluate(
      chart: chart,
      session: session,
      coveredSections: {
        for (final MapEntry(:key, :value) in coverModes.entries)
          if (value != RememberCoverMode.none) key,
      },
    );
  }
}
