import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:rhythm_tweezers/src/core/diagnostics/app_logger.dart';
import 'package:rhythm_tweezers/src/features/levels/application/level_catalog_repository.dart';
import 'package:rhythm_tweezers/src/features/levels/application/level_library.dart';
import 'package:rhythm_tweezers/src/features/levels/domain/game_mode.dart';
import 'package:rhythm_tweezers/src/features/levels/domain/level_catalog.dart';
import 'package:rhythm_tweezers/src/features/levels/domain/level_id.dart';
import 'package:rhythm_tweezers/src/features/progress/application/level_progress_repository.dart';
import 'package:rhythm_tweezers/src/features/progress/application/level_progress_store.dart';
import 'package:rhythm_tweezers/src/features/progress/domain/level_progress.dart';
import 'package:rhythm_tweezers/src/features/progress/domain/level_result.dart';
import 'package:rhythm_tweezers/src/infrastructure/progress/shared_preferences_level_progress_repository.dart';

final _first = LevelId('test:first');
final _second = LevelId('test:second');

LevelCatalog _catalog() => LevelCatalog([
  LevelEntry(id: _first, number: 1, title: 'First'),
  LevelEntry(
    id: _second,
    number: 2,
    title: 'Second',
    unlock: PerfectClearRequirement(_first),
  ),
]);

void main() {
  group('LevelResult', () {
    test('uses the 60/80 rank thresholds', () {
      expect(
        LevelResult(score: 59, isPerfect: false).rank,
        PerformanceRank.tryAgain,
      );
      expect(LevelResult(score: 60, isPerfect: false).rank, PerformanceRank.ok);
      expect(LevelResult(score: 79, isPerfect: false).rank, PerformanceRank.ok);
      expect(
        LevelResult(score: 80, isPerfect: false).rank,
        PerformanceRank.superb,
      );
    });

    test('rejects scores outside 0–100', () {
      expect(() => LevelResult(score: 101, isPerfect: false), throwsRangeError);
      expect(() => LevelResult(score: -1, isPerfect: false), throwsRangeError);
    });
  });

  test('progress keeps the best score and rank and never loses a perfect', () {
    final progress = LevelProgress.first(
      LevelResult(score: 100, isPerfect: true),
    ).merge(LevelResult(score: 40, isPerfect: false));

    expect(progress.bestScore, 100);
    expect(progress.bestRank, PerformanceRank.superb);
    expect(progress.perfectCleared, isTrue);
    expect(progress.plays, 2);
  });

  test('a perfect clear on level 1 unlocks level 2', () {
    final catalog = _catalog();
    final before = ProgressSnapshot.empty.withResult(
      _first,
      LevelResult(score: 95, isPerfect: false),
      mode: GameMode.normal,
    );
    final after = before.withResult(
      _first,
      LevelResult(score: 100, isPerfect: true),
      mode: GameMode.normal,
    );

    expect(catalog.entries.last.isUnlocked(before), isFalse);
    expect(catalog.entries.last.isUnlocked(after), isTrue);
    expect(catalog.newlyUnlocked(before, after).single.id, _second);
  });

  test('catalog rejects duplicates and dangling unlock rules', () {
    expect(
      () => LevelCatalog([
        LevelEntry(id: _first, number: 1, title: 'A'),
        LevelEntry(id: _first, number: 2, title: 'B'),
      ]),
      throwsArgumentError,
    );
    expect(
      () => LevelCatalog([
        LevelEntry(
          id: _second,
          number: 1,
          title: 'B',
          unlock: PerfectClearRequirement(_first),
        ),
      ]),
      throwsArgumentError,
    );
  });

  test('modes keep separate results', () {
    final snapshot = ProgressSnapshot.empty
        .withResult(
          _first,
          LevelResult(score: 100, isPerfect: true),
          mode: GameMode.hard,
        )
        .withResult(
          _first,
          LevelResult(score: 70, isPerfect: false),
          mode: GameMode.normal,
        );

    expect(snapshot.of(_first, GameMode.normal)?.bestScore, 70);
    expect(snapshot.of(_first, GameMode.hard)?.bestScore, 100);
    expect(snapshot.hasPerfectClear(_first, GameMode.normal), isFalse);
    expect(snapshot.hasPerfectClear(_first, GameMode.hard), isTrue);
    expect(
      _catalog().entries.last.isUnlocked(snapshot),
      isFalse,
      reason: 'unlock rules count Normal unless they name a mode',
    );
  });

  group('SharedPreferencesLevelProgressRepository codec', () {
    test('round-trips a snapshot with both modes', () {
      final snapshot = ProgressSnapshot.empty
          .withResult(
            _first,
            LevelResult(score: 100, isPerfect: true),
            mode: GameMode.normal,
          )
          .withResult(
            _second,
            LevelResult(score: 61, isPerfect: false),
            mode: GameMode.normal,
          )
          .withResult(
            _first,
            LevelResult(score: 82, isPerfect: false),
            mode: GameMode.hard,
          );

      final decoded = SharedPreferencesLevelProgressRepository.decode(
        SharedPreferencesLevelProgressRepository.encode(snapshot),
      );

      expect(decoded.modes, snapshot.modes);
    });

    test('drops malformed entries and unknown modes but keeps valid ones', () {
      final decoded = SharedPreferencesLevelProgressRepository.decode('''
        {
          "normal": {
            "test:first": {"bestScore": 90, "bestRank": "superb", "perfect": false, "plays": 3},
            "test:second": {"bestScore": 900, "bestRank": "superb", "perfect": false, "plays": 1},
            "test:third": {"bestScore": 50, "bestRank": "legendary", "perfect": false, "plays": 1},
            "test:fourth": "nope"
          },
          "expert": {
            "test:first": {"bestScore": 90, "bestRank": "superb", "perfect": false, "plays": 3}
          }
        }
      ''');

      expect(decoded.modes.keys, [GameMode.normal]);
      expect(decoded.modes[GameMode.normal]!.keys, [_first]);
      expect(decoded.of(_first, GameMode.normal)?.plays, 3);
    });

    test('reads a save from before modes as Normal progress', () {
      final levels = SharedPreferencesLevelProgressRepository.decodeLevels(
        jsonDecode('''
          {"test:first": {"bestScore": 100, "bestRank": "superb", "perfect": true, "plays": 2}}
        '''),
      );

      expect(levels[_first]?.perfectCleared, isTrue);
      expect(levels[_first]?.plays, 2);
    });
  });

  group('LevelProgressStore', () {
    late _MemoryProgressRepository repository;
    late LevelProgressStore store;
    late _RecordingLogger logger;

    setUp(() async {
      repository = _MemoryProgressRepository();
      logger = _RecordingLogger();
      final library = LevelLibrary(_FixedCatalogRepository(_catalog()));
      await library.load();
      store = LevelProgressStore(
        repository: repository,
        library: library,
        logger: logger,
      );
      await store.load();
    });

    test('records synchronously and reports new unlocks', () async {
      final first = store.record(
        _first,
        GameMode.normal,
        LevelResult(score: 70, isPerfect: false),
      );
      expect(first.isNewBest, isFalse);
      expect(first.newlyUnlocked, isEmpty);
      expect(first.newlyOpenedModes, isEmpty);

      final second = store.record(
        _first,
        GameMode.normal,
        LevelResult(score: 100, isPerfect: true),
      );
      expect(second.isNewBest, isTrue);
      expect(second.newlyUnlocked.single.id, _second);
      expect(second.newlyOpenedModes, [GameMode.hard]);
      expect(
        store.progress.value.hasPerfectClear(_first, GameMode.normal),
        isTrue,
      );

      final third = store.record(
        _first,
        GameMode.normal,
        LevelResult(score: 90, isPerfect: false),
      );
      expect(third.isNewBest, isFalse);
      expect(third.newlyUnlocked, isEmpty);
      expect(third.newlyOpenedModes, isEmpty);

      await store.idle;
      expect(repository.saved.length, 3);
      expect(repository.saved.last.of(_first, GameMode.normal)?.plays, 3);
    });

    test('a Hard result is its own best and opens nothing', () {
      store.record(
        _first,
        GameMode.normal,
        LevelResult(score: 90, isPerfect: false),
      );
      final hard = store.record(
        _first,
        GameMode.hard,
        LevelResult(score: 100, isPerfect: true),
      );

      expect(hard.isNewBest, isFalse, reason: 'first Hard play');
      expect(hard.newlyUnlocked, isEmpty);
      expect(hard.newlyOpenedModes, isEmpty);
      expect(store.progress.value.of(_first, GameMode.normal)?.bestScore, 90);
    });

    test('a failed write is logged and keeps the in-memory result', () async {
      repository.failWrites = true;
      store.record(
        _first,
        GameMode.normal,
        LevelResult(score: 100, isPerfect: true),
      );
      await store.idle;

      expect(logger.errors, hasLength(1));
      expect(
        store.progress.value.hasPerfectClear(_first, GameMode.normal),
        isTrue,
      );
    });
  });
}

final class _FixedCatalogRepository implements LevelCatalogRepository {
  _FixedCatalogRepository(this.catalog);

  final LevelCatalog catalog;

  @override
  Future<LevelCatalog> loadCatalog() async => catalog;
}

final class _MemoryProgressRepository implements LevelProgressRepository {
  final saved = <ProgressSnapshot>[];
  var failWrites = false;

  @override
  Future<ProgressSnapshot> load() async => ProgressSnapshot.empty;

  @override
  Future<void> save(ProgressSnapshot snapshot) async {
    if (failWrites) throw StateError('disk full');
    saved.add(snapshot);
  }
}

final class _RecordingLogger implements AppLogger {
  final errors = <String>[];

  @override
  void error(String message, {Object? error, StackTrace? stackTrace}) =>
      errors.add(message);

  @override
  void info(String message) {}
}
