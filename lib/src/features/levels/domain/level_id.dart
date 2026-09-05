/// Stable identifier passed between the level library, navigation, and gameplay.
final class LevelId {
  const LevelId._(this.value);

  factory LevelId(String value) {
    if (value.trim().isEmpty) {
      throw ArgumentError.value(value, 'value', 'Level ID cannot be empty.');
    }
    return LevelId._(value);
  }

  static const bundledMvp = LevelId._('bundled:mvp');

  final String value;

  @override
  bool operator ==(Object other) => other is LevelId && other.value == value;

  @override
  int get hashCode => value.hashCode;

  @override
  String toString() => value;
}
