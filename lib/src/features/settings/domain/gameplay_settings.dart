final class GameplaySettings {
  const GameplaySettings({this.inputOffset = Duration.zero});

  /// Added to the native song position before input judgement.
  final Duration inputOffset;

  GameplaySettings copyWith({Duration? inputOffset}) =>
      GameplaySettings(inputOffset: inputOffset ?? this.inputOffset);
}
