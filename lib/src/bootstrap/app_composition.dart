import 'package:shared_preferences/shared_preferences.dart';

import '../core/diagnostics/app_logger.dart';
import '../features/gameplay/presentation/gameplay_view_model.dart';
import '../features/levels/application/rhythm_level_repository.dart';
import '../features/levels/domain/level_id.dart';
import '../features/settings/application/gameplay_settings_repository.dart';
import '../infrastructure/audio/soloud_rhythm_audio_engine.dart';
import '../infrastructure/diagnostics/developer_app_logger.dart';
import '../infrastructure/levels/riq/bundled_rhythm_level_repository.dart';
import '../infrastructure/settings/shared_preferences_gameplay_settings_repository.dart';

/// The only place where application ports are bound to production adapters.
final class AppComposition {
  AppComposition._({
    required this.logger,
    required this._levelRepository,
    required this._settingsRepository,
  });

  factory AppComposition.production() => AppComposition._(
    logger: const DeveloperAppLogger(),
    levelRepository: const BundledRhythmLevelRepository(),
    settingsRepository: SharedPreferencesGameplaySettingsRepository(
      SharedPreferencesAsync(),
    ),
  );

  final AppLogger logger;
  final RhythmLevelRepository _levelRepository;
  final GameplaySettingsRepository _settingsRepository;

  GameplayViewModel createGameplayViewModel(LevelId levelId) =>
      GameplayViewModel(
        levelId: levelId,
        levelRepository: _levelRepository,
        audio: SoLoudRhythmAudioEngine(),
        settingsRepository: _settingsRepository,
        logger: logger,
      );
}
