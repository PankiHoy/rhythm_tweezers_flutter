import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../../features/levels/domain/game_mode.dart';
import '../../features/levels/domain/level_id.dart';
import '../../features/progress/application/level_progress_repository.dart';
import '../../features/progress/domain/level_progress.dart';
import '../../features/progress/domain/level_result.dart';

/// Stores every level's best result per mode as one versioned JSON document.
///
/// Saves from before modes existed ([legacyKey]) are read as Normal progress
/// until the first write moves them to [key].
final class SharedPreferencesLevelProgressRepository
    implements LevelProgressRepository {
  SharedPreferencesLevelProgressRepository(this._preferences);

  static const key = 'progress.modes.v2';
  static const legacyKey = 'progress.levels.v1';

  final SharedPreferencesAsync _preferences;

  @override
  Future<ProgressSnapshot> load() async {
    final source = await _preferences.getString(key);
    if (source != null) return decode(source);
    final legacy = await _preferences.getString(legacyKey);
    if (legacy == null) return ProgressSnapshot.empty;
    return ProgressSnapshot({
      GameMode.normal: decodeLevels(jsonDecode(legacy)),
    });
  }

  @override
  Future<void> save(ProgressSnapshot snapshot) async {
    await _preferences.setString(key, encode(snapshot));
    await _preferences.remove(legacyKey);
  }

  static String encode(ProgressSnapshot snapshot) => jsonEncode({
    for (final MapEntry(key: mode, value: levels) in snapshot.modes.entries)
      mode.name: {
        for (final MapEntry(key: id, value: progress) in levels.entries)
          id.value: {
            'bestScore': progress.bestScore,
            'bestRank': progress.bestRank.name,
            'perfect': progress.perfectCleared,
            'plays': progress.plays,
          },
      },
  });

  /// Skips unknown modes and malformed entries instead of discarding the
  /// whole save.
  static ProgressSnapshot decode(String source) {
    final root = jsonDecode(source);
    if (root is! Map<String, dynamic>) return ProgressSnapshot.empty;
    final modes = GameMode.values.asNameMap();
    return ProgressSnapshot({
      for (final MapEntry(:key, :value) in root.entries)
        ?modes[key]: decodeLevels(value),
    });
  }

  /// One mode's `{levelId: progress}` map.
  static Map<LevelId, LevelProgress> decodeLevels(Object? root) {
    if (root is! Map<String, dynamic>) return const {};
    final levels = <LevelId, LevelProgress>{};
    for (final MapEntry(:key, :value) in root.entries) {
      if (key.trim().isEmpty || value is! Map<String, dynamic>) continue;
      final score = value['bestScore'];
      final rank = PerformanceRank.values.asNameMap()[value['bestRank']];
      final perfect = value['perfect'];
      final plays = value['plays'];
      if (score is! int ||
          score < 0 ||
          score > LevelResult.maxScore ||
          rank == null ||
          perfect is! bool ||
          plays is! int ||
          plays < 1) {
        continue;
      }
      levels[LevelId(key)] = LevelProgress(
        bestScore: score,
        bestRank: rank,
        perfectCleared: perfect,
        plays: plays,
      );
    }
    return levels;
  }
}
