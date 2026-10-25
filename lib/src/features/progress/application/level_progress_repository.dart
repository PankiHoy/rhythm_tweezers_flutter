import '../domain/level_progress.dart';

abstract interface class LevelProgressRepository {
  Future<ProgressSnapshot> load();
  Future<void> save(ProgressSnapshot snapshot);
}
