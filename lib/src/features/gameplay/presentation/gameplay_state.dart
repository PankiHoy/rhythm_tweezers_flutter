import 'package:flutter/foundation.dart';

import '../application/gameplay_failure.dart';

enum GameplayPhase {
  loading,
  reveal,
  ready,
  playing,
  paused,

  /// Short celebration between the last vegetable and the results.
  cleared,
  results,
  error,
}

/// Word of the count-in currently on screen; copy comes from the brand.
enum CountInCue { ready, go }

@immutable
final class GameplayUiState {
  const GameplayUiState({required this.phase, this.countIn, this.failure});

  const GameplayUiState.loading()
    : phase = GameplayPhase.loading,
      countIn = null,
      failure = null;

  final GameplayPhase phase;
  final CountInCue? countIn;
  final GameplayFailure? failure;

  @override
  bool operator ==(Object other) =>
      other is GameplayUiState &&
      phase == other.phase &&
      countIn == other.countIn &&
      failure == other.failure;

  @override
  int get hashCode => Object.hash(phase, countIn, failure);
}

/// Low-frequency HUD data. It changes once per vegetable, never per frame.
@immutable
final class GameplayHudState {
  const GameplayHudState({required this.remaining, required this.total});

  static const empty = GameplayHudState(remaining: 0, total: 0);

  /// Vegetables left including the one on stage, as in the reference game.
  final int remaining;
  final int total;

  @override
  bool operator ==(Object other) =>
      other is GameplayHudState &&
      other.remaining == remaining &&
      other.total == total;

  @override
  int get hashCode => Object.hash(remaining, total);
}
