import '../domain/gameplay_settings.dart';

abstract interface class GameplaySettingsRepository {
  Future<GameplaySettings> load();
  Future<void> save(GameplaySettings settings);
}
