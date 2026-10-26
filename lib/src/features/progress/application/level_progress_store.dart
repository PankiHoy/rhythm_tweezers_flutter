import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../../core/diagnostics/app_logger.dart';
import '../../levels/application/level_library.dart';
import '../../levels/domain/game_mode.dart';
import '../../levels/domain/level_catalog.dart';
import '../../levels/domain/level_id.dart';
import '../../levels/domain/level_unlock_policy.dart';
import '../domain/level_progress.dart';
import '../domain/level_result.dart';
import 'level_progress_repository.dart';

/// What recording one play-through changed for the player.
final class RecordedResult {
  const RecordedResult({
    required this.result,
    required this.isNewBest,
    required this.newlyUnlocked,
    this.newlyOpenedModes = const [],
  });

  final LevelResult result;

  /// Beat an earlier score in the same mode; a first play is never a new
  /// best.
  final bool isNewBest;
  final List<LevelEntry> newlyUnlocked;

  /// Modes of the played level that this result opened, such as Hard after
  /// a Perfect on Normal.
  final List<GameMode> newlyOpenedModes;
}

/// Port consumed by gameplay so it never depends on how progress is stored.
abstract interface class LevelResultRecorder {
  RecordedResult record(LevelId id, GameMode mode, LevelResult result);
}

/// In-memory source of truth for progress, persisted in the background.
///
/// Recording is synchronous so result screens and unlock banners never wait
/// on storage. Writes are serialized, and a failed write is logged without
/// losing the in-memory result for the rest of the session.
final class LevelProgressStore implements LevelResultRecorder {
  LevelProgressStore({
    required this._repository,
    required this._library,
    required this._logger,
  });

  final LevelProgressRepository _repository;
  final LevelLibrary _library;
  final AppLogger _logger;
  final ValueNotifier<ProgressSnapshot> _progress = ValueNotifier(
    ProgressSnapshot.empty,
  );
  Future<void> _pendingWrite = Future.value();
  Future<void>? _loading;

  ValueListenable<ProgressSnapshot> get progress => _progress;

  Future<void> load() => _loading ??= _load();

  Future<void> _load() async {
    try {
      _progress.value = await _repository.load();
    } catch (error, stackTrace) {
      _logger.error(
        'Could not load level progress; starting fresh.',
        error: error,
        stackTrace: stackTrace,
      );
    }
  }

  @override
  RecordedResult record(LevelId id, GameMode mode, LevelResult result) {
    final before = _progress.value;
    final after = before.withResult(id, result, mode: mode);
    _progress.value = after;
    _persist(after);
    final previousBest = before.of(id, mode)?.bestScore;
    return RecordedResult(
      result: result,
      isNewBest: previousBest != null && result.score > previousBest,
      newlyUnlocked: _library.catalog?.newlyUnlocked(before, after) ?? const [],
      newlyOpenedModes: LevelUnlockPolicy.newlyOpenedModes(id, before, after),
    );
  }

  /// Completes once every write requested so far has finished.
  @visibleForTesting
  Future<void> get idle => _pendingWrite;

  void _persist(ProgressSnapshot snapshot) {
    _pendingWrite = _pendingWrite.then((_) async {
      try {
        await _repository.save(snapshot);
      } catch (error, stackTrace) {
        _logger.error(
          'Could not save level progress.',
          error: error,
          stackTrace: stackTrace,
        );
      }
    });
  }
}
