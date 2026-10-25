final class GameplaySettings {
  const GameplaySettings({this.inputOffset = Duration.zero});

  /// Added to the native song position before input judgement.
  final Duration inputOffset;

  /// Where an input heard at [audioPosition] is judged. Calibration moves
  /// judgement only; music and rendering keep following the audio position.
  Duration judgementPositionFor(Duration audioPosition) {
    final calibrated = audioPosition + inputOffset;
    return calibrated.isNegative ? Duration.zero : calibrated;
  }

  GameplaySettings copyWith({Duration? inputOffset}) =>
      GameplaySettings(inputOffset: inputOffset ?? this.inputOffset);
}
