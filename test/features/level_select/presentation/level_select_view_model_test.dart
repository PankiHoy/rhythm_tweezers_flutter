import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rhythm_tweezers/src/features/level_select/presentation/level_select_view_model.dart';
import 'package:rhythm_tweezers/src/features/levels/domain/level_catalog.dart';
import 'package:rhythm_tweezers/src/features/levels/domain/level_id.dart';
import 'package:rhythm_tweezers/src/features/levels/domain/level_unlock_policy.dart';
import 'package:rhythm_tweezers/src/features/progress/domain/level_progress.dart';

final _slot = LevelId('test:slot');
final _first = LevelId('test:first');
final _second = LevelId('test:second');

final _catalog = LevelCatalog([
  LevelEntry(id: _slot, number: 1, available: false),
  LevelEntry(id: _first, number: 2),
  LevelEntry(id: _second, number: 3, unlock: PerfectClearRequirement(_first)),
]);

List<bool> _unlocked({required bool unlockAll}) {
  final viewModel = LevelSelectViewModel(
    catalog: _catalog,
    progress: ValueNotifier(ProgressSnapshot.empty),
    unlockPolicy: LevelUnlockPolicy(unlockAll: unlockAll),
  );
  final result = [for (final tile in viewModel.tiles.value) tile.unlocked];
  viewModel.dispose();
  return result;
}

void main() {
  test('rules apply by default and coming-soon slots never open', () {
    expect(_unlocked(unlockAll: false), [false, true, false]);
  });

  test('the playtest switch opens every available level', () {
    expect(_unlocked(unlockAll: true), [false, true, true]);
  });
}
