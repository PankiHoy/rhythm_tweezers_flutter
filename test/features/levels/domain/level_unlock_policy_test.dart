import 'package:flutter_test/flutter_test.dart';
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

  final Set<LevelId> perfected;

  @override
  bool hasCleared(LevelId id) => perfected.contains(id);

  @override
  bool hasPerfectClear(LevelId id) => perfected.contains(id);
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
}
