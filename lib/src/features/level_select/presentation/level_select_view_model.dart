import 'package:flutter/foundation.dart';

import '../../levels/domain/game_mode.dart';
import '../../levels/domain/level_catalog.dart';
import '../../levels/domain/level_unlock_policy.dart';
import '../../progress/domain/level_progress.dart';

/// One mode of a level as the mode picker shows it.
@immutable
final class ModeSlotState {
  const ModeSlotState({
    required this.mode,
    required this.progress,
    required this.open,
  });

  final GameMode mode;
  final LevelProgress? progress;
  final bool open;

  @override
  bool operator ==(Object other) =>
      other is ModeSlotState &&
      other.mode == mode &&
      other.progress == progress &&
      other.open == open;

  @override
  int get hashCode => Object.hash(mode, progress, open);
}

@immutable
final class LevelTileState {
  LevelTileState({
    required this.entry,
    required this.unlocked,
    required Iterable<ModeSlotState> modes,
    this.requiredLevel,
  }) : modes = List.unmodifiable(modes);

  final LevelEntry entry;
  final bool unlocked;

  /// Every mode in [GameMode] order.
  final List<ModeSlotState> modes;

  /// Level whose perfect clear opens this one, while it is still locked.
  final LevelEntry? requiredLevel;

  ModeSlotState modeState(GameMode mode) => modes[mode.index];

  /// Normal progress; the tile's plaque shows it.
  LevelProgress? get progress => modeState(GameMode.normal).progress;

  @override
  bool operator ==(Object other) =>
      other is LevelTileState &&
      other.entry.id == entry.id &&
      other.unlocked == unlocked &&
      listEquals(other.modes, modes) &&
      other.requiredLevel?.id == requiredLevel?.id;

  @override
  int get hashCode =>
      Object.hash(entry.id, unlocked, Object.hashAll(modes), requiredLevel?.id);
}

/// Projects the catalog and live progress into selectable tiles.
final class LevelSelectViewModel {
  LevelSelectViewModel({
    required this._catalog,
    required ValueListenable<ProgressSnapshot> progress,
    this._unlockPolicy = const LevelUnlockPolicy(),
  }) : _progress = progress {
    _tiles.value = _project(progress.value);
    _progress.addListener(_onProgressChanged);
  }

  final LevelCatalog _catalog;
  final ValueListenable<ProgressSnapshot> _progress;
  final LevelUnlockPolicy _unlockPolicy;
  final ValueNotifier<List<LevelTileState>> _tiles = ValueNotifier(const []);

  ValueListenable<List<LevelTileState>> get tiles => _tiles;

  void _onProgressChanged() {
    final next = _project(_progress.value);
    if (!listEquals(next, _tiles.value)) _tiles.value = next;
  }

  List<LevelTileState> _project(ProgressSnapshot snapshot) => List.unmodifiable(
    [for (final entry in _catalog.entries) _tileFor(entry, snapshot)],
  );

  LevelTileState _tileFor(LevelEntry entry, ProgressSnapshot snapshot) {
    final unlocked = _unlockPolicy.isOpen(entry, snapshot);
    return LevelTileState(
      entry: entry,
      unlocked: unlocked,
      modes: [
        for (final mode in GameMode.values)
          ModeSlotState(
            mode: mode,
            progress: snapshot.of(entry.id, mode),
            open: _unlockPolicy.isModeOpen(entry, mode, snapshot),
          ),
      ],
      requiredLevel: switch (entry.unlock) {
        PerfectClearRequirement(:final levelId)
            when entry.available && !unlocked =>
          _catalog.entryFor(levelId),
        _ => null,
      },
    );
  }

  void dispose() {
    _progress.removeListener(_onProgressChanged);
    _tiles.dispose();
  }
}
