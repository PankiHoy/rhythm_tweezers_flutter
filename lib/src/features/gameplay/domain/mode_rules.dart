import '../../levels/domain/game_mode.dart';
import 'game_session.dart';

/// What a [GameMode] changes about play: how strictly input is judged and
/// whether the Remember covers hide part of the beard.
final class ModeRules {
  const ModeRules({required this.windows, required this.remember});

  static const normal = ModeRules(windows: TimingWindows(), remember: false);

  static const hard = ModeRules(
    windows: TimingWindows(
      perfect: Duration(milliseconds: 35),
      near: Duration(milliseconds: 100),
    ),
    remember: true,
  );

  static ModeRules of(GameMode mode) => switch (mode) {
    GameMode.normal => normal,
    GameMode.hard => hard,
  };

  final TimingWindows windows;

  /// Leaves cover sections so they must be plucked from memory.
  final bool remember;
}
