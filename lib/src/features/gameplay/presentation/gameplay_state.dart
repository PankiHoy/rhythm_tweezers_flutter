import 'package:flutter/foundation.dart';

import '../../levels/domain/rhythm_chart.dart';
import '../application/gameplay_failure.dart';

enum GameplayPhase { loading, reveal, ready, playing, paused, results, error }

@immutable
final class GameplayUiState {
  const GameplayUiState({required this.phase, this.countIn, this.failure});

  const GameplayUiState.loading()
    : phase = GameplayPhase.loading,
      countIn = null,
      failure = null;

  final GameplayPhase phase;
  final String? countIn;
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

@immutable
final class PluckEffectEvent {
  const PluckEffectEvent({
    required this.serial,
    required this.cue,
    required this.jawBeat,
    required this.pullProgress,
  });

  final int serial;
  final HairCue cue;
  final double jawBeat;
  final double pullProgress;
}
