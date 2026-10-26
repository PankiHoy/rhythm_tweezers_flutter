/// Difficulty a level is played at. Progress and unlocks are kept per mode.
enum GameMode {
  /// Standard timing, every hair in sight.
  normal,

  /// Tighter timing windows and the Remember covers.
  hard;

  /// Parses a stored or routed name; unknown names fall back to [normal].
  static GameMode parse(String? name) =>
      values.asNameMap()[name] ?? GameMode.normal;
}
