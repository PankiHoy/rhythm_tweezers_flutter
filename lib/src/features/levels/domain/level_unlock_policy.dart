import 'game_mode.dart';
import 'level_catalog.dart';
import 'level_id.dart';

/// Decides whether the player may open a catalog entry, and in which modes.
///
/// The route guard and the level list ask the same policy, so a level can
/// never look open in one place and locked in the other.
final class LevelUnlockPolicy {
  const LevelUnlockPolicy({this.unlockAll = false});

  /// Playtest switch: every available level and mode opens regardless of
  /// progress. Unlock rules stay in place and apply again once this is false.
  final bool unlockAll;

  /// A reserved "coming soon" slot never opens, even with [unlockAll].
  bool isOpen(LevelEntry entry, LevelCompletionLookup completion) =>
      entry.available && (unlockAll || entry.isUnlocked(completion));

  /// Whether [mode] of an open [entry] may be played.
  bool isModeOpen(
    LevelEntry entry,
    GameMode mode,
    LevelCompletionLookup completion,
  ) =>
      isOpen(entry, completion) &&
      (unlockAll || modeRequirement(entry.id, mode).isSatisfiedBy(completion));

  /// Hard opens per level once that level is perfected on Normal.
  static UnlockRequirement modeRequirement(LevelId id, GameMode mode) =>
      switch (mode) {
        GameMode.normal => const AlwaysUnlocked(),
        GameMode.hard => PerfectClearRequirement(id),
      };

  /// Modes of level [id] that [before] kept closed and [after] opens. The
  /// playtest switch is ignored so the unlock is still announced.
  static List<GameMode> newlyOpenedModes(
    LevelId id,
    LevelCompletionLookup before,
    LevelCompletionLookup after,
  ) => [
    for (final mode in GameMode.values)
      if (!modeRequirement(id, mode).isSatisfiedBy(before) &&
          modeRequirement(id, mode).isSatisfiedBy(after))
        mode,
  ];
}
