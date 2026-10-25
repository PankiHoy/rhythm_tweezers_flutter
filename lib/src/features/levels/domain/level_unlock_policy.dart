import 'level_catalog.dart';

/// Decides whether the player may open a catalog entry.
///
/// The route guard and the level list ask the same policy, so a level can
/// never look open in one place and locked in the other.
final class LevelUnlockPolicy {
  const LevelUnlockPolicy({this.unlockAll = false});

  /// Playtest switch: every available level opens regardless of progress.
  /// Unlock rules stay in the catalog and apply again once this is false.
  final bool unlockAll;

  /// A reserved "coming soon" slot never opens, even with [unlockAll].
  bool isOpen(LevelEntry entry, LevelCompletionLookup completion) =>
      entry.available && (unlockAll || entry.isUnlocked(completion));
}
