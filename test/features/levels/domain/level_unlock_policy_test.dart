import 'package:flutter_test/flutter_test.dart';
import 'package:rhythm_tweezers/src/features/levels/domain/game_mode.dart';
import 'package:rhythm_tweezers/src/features/levels/domain/level_catalog.dart';
import 'package:rhythm_tweezers/src/features/levels/domain/level_id.dart';
import 'package:rhythm_tweezers/src/features/levels/domain/level_unlock_policy.dart';

final _first = LevelId('test:first');

final _open = LevelEntry(id: _first, number: 1);
final _gated = LevelEntry(
  id: LevelId('test:gated'),
  number: 2,
  unlock: PerfectClearRequirement(_first),
);
final _slot = LevelEntry(id: LevelId('test:slot'), number: 3, available: false);

final class _Completion implements LevelCompletionLookup {
  const _Completion({this.perfected = const {}});

  /// Levels perfected on Normal.
  final Set<LevelId> perfected;

  @override
  bool hasCleared(LevelId id, GameMode mode) => hasPerfectClear(id, mode);

  @override
  bool hasPerfectClear(LevelId id, GameMode mode) =>
      mode == GameMode.normal && perfected.contains(id);
}

void main() {
  test('catalog rules decide by default', () {
    const policy = LevelUnlockPolicy();

    expect(policy.isOpen(_open, const _Completion()), isTrue);
    expect(policy.isOpen(_gated, const _Completion()), isFalse);
    expect(policy.isOpen(_gated, _Completion(perfected: {_first})), isTrue);
  });

  test('the playtest switch skips rules but not missing levels', () {
    const policy = LevelUnlockPolicy(unlockAll: true);

    expect(policy.isOpen(_gated, const _Completion()), isTrue);
    expect(policy.isOpen(_slot, const _Completion()), isFalse);
  });

  test('a coming-soon slot never opens', () {
    expect(
      const LevelUnlockPolicy().isOpen(_slot, const _Completion()),
      isFalse,
    );
  });

  test('Hard opens once the level is perfected on Normal', () {
    const policy = LevelUnlockPolicy();
    final perfected = _Completion(perfected: {_first});

    expect(
      policy.isModeOpen(_open, GameMode.normal, const _Completion()),
      isTrue,
    );
    expect(
      policy.isModeOpen(_open, GameMode.hard, const _Completion()),
      isFalse,
    );
    expect(policy.isModeOpen(_open, GameMode.hard, perfected), isTrue);
    expect(
      policy.isModeOpen(_gated, GameMode.hard, perfected),
      isFalse,
      reason: 'the gated level itself is not perfected yet',
    );
  });

  test('a locked level keeps every mode closed', () {
    expect(
      const LevelUnlockPolicy().isModeOpen(
        _gated,
        GameMode.normal,
        const _Completion(),
      ),
      isFalse,
    );
  });

  test('the playtest switch opens Hard too', () {
    expect(
      const LevelUnlockPolicy(unlockAll: true)
          .isModeOpen(_open, GameMode.hard, const _Completion()),
      isTrue,
    );
  });

  test('newly opened modes report Hard exactly once', () {
    final perfected = _Completion(perfected: {_first});

    expect(
      LevelUnlockPolicy.newlyOpenedModes(
        _first,
        const _Completion(),
        perfected,
      ),
      [GameMode.hard],
    );
    expect(
      LevelUnlockPolicy.newlyOpenedModes(_first, perfected, perfected),
      isEmpty,
    );
  });
}
