import '../domain/level_id.dart';
import '../domain/rhythm_level.dart';

abstract interface class RhythmLevelRepository {
  Future<RhythmLevel> load(LevelId id);
}
