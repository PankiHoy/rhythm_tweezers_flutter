import 'level_id.dart';

/// Read-only view of what the player has achieved, used to evaluate unlocks
/// without making the level catalog depend on a progress implementation.
abstract interface class LevelCompletionLookup {
  bool hasCleared(LevelId id);
  bool hasPerfectClear(LevelId id);
}

/// Declarative gate attached to a catalog entry.
sealed class UnlockRequirement {
  const UnlockRequirement();

  bool isSatisfiedBy(LevelCompletionLookup completion);
}

final class AlwaysUnlocked extends UnlockRequirement {
  const AlwaysUnlocked();

  @override
  bool isSatisfiedBy(LevelCompletionLookup completion) => true;
}

final class PerfectClearRequirement extends UnlockRequirement {
  const PerfectClearRequirement(this.levelId);

  final LevelId levelId;

  @override
  bool isSatisfiedBy(LevelCompletionLookup completion) =>
      completion.hasPerfectClear(levelId);

  @override
  bool operator ==(Object other) =>
      other is PerfectClearRequirement && other.levelId == levelId;

  @override
  int get hashCode => levelId.hashCode;
}

/// Presentation metadata for one selectable level. The playable chart and
/// music are resolved separately by [RhythmLevelRepository].
///
/// [number] is the position in the catalog, not part of the identity, so
/// reordering levels never loses progress.
final class LevelEntry {
  const LevelEntry({
    required this.id,
    required this.number,
    this.title,
    this.unlock = const AlwaysUnlocked(),
    this.available = true,
  });

  final LevelId id;
  final int number;

  /// Optional name; screens fall back to a numbered label.
  final String? title;
  final UnlockRequirement unlock;

  /// False for a reserved "coming soon" slot with no chart or music yet.
  final bool available;

  bool isUnlocked(LevelCompletionLookup completion) =>
      available && unlock.isSatisfiedBy(completion);
}

/// Ordered, immutable list of levels offered by the level-selection screen.
final class LevelCatalog {
  LevelCatalog(Iterable<LevelEntry> entries)
    : entries = List.unmodifiable(entries) {
    final ids = <LevelId>{};
    for (final entry in this.entries) {
      if (!ids.add(entry.id)) {
        throw ArgumentError.value(entry.id, 'entries', 'Duplicate level id.');
      }
    }
    for (final entry in this.entries) {
      if (entry.unlock case PerfectClearRequirement(:final levelId)
          when !ids.contains(levelId)) {
        throw ArgumentError.value(
          levelId,
          'entries',
          'Unlock requirement references an unknown level.',
        );
      }
    }
  }

  final List<LevelEntry> entries;

  LevelEntry? entryFor(LevelId id) {
    for (final entry in entries) {
      if (entry.id == id) return entry;
    }
    return null;
  }

  /// Entries that [before] kept locked but [after] opens.
  List<LevelEntry> newlyUnlocked(
    LevelCompletionLookup before,
    LevelCompletionLookup after,
  ) => [
    for (final entry in entries)
      if (!entry.isUnlocked(before) && entry.isUnlocked(after)) entry,
  ];
}
