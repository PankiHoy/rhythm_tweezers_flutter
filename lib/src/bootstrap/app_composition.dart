import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../core/audio/ui_audio.dart';
import '../core/branding/app_brand.dart';
import '../core/branding/default_brand.dart';
import '../core/diagnostics/app_logger.dart';
import '../core/skin/game_skin.dart';
import '../features/gameplay/application/gameplay_level_preparer.dart';
import '../features/gameplay/application/level_outro.dart';
import '../features/gameplay/presentation/gameplay_view_model.dart';
import '../features/gameplay/presentation/rendering/garden_assets.dart';
import '../features/level_select/presentation/level_select_view_model.dart';
import '../features/levels/application/level_library.dart';
import '../features/levels/application/rhythm_level_repository.dart';
import '../features/levels/domain/game_mode.dart';
import '../features/levels/domain/level_id.dart';
import '../features/levels/domain/level_unlock_policy.dart';
import '../features/onboarding/application/onboarding_store.dart';
import '../features/progress/application/level_progress_store.dart';
import '../features/settings/application/gameplay_settings_repository.dart';
import '../features/startup/application/app_startup.dart';
import '../infrastructure/audio/soloud_mixer_host.dart';
import '../infrastructure/audio/soloud_rhythm_audio_engine.dart';
import '../infrastructure/audio/soloud_ui_audio.dart';
import '../infrastructure/diagnostics/developer_app_logger.dart';
import '../infrastructure/levels/bundled/bundled_level_library.dart';
import '../infrastructure/onboarding/shared_preferences_onboarding_repository.dart';
import '../infrastructure/progress/shared_preferences_level_progress_repository.dart';
import '../infrastructure/settings/shared_preferences_gameplay_settings_repository.dart';
import '../infrastructure/skins/placeholder_skin.dart';

/// The only place where application ports are bound to production adapters,
/// and where the brand and audiovisual skin are chosen.
final class AppComposition {
  AppComposition._({
    required this.logger,
    required this.brand,
    required this.skin,
    required this.levelLibrary,
    required this.progress,
    required this.onboarding,
    required this.uiAudio,
    required this._mixerHost,
    required this._levelRepository,
    required this._settingsRepository,
  });

  factory AppComposition.production() {
    const logger = DeveloperAppLogger();
    final preferences = SharedPreferencesAsync();
    final bundledLevels = BundledLevelLibrary();
    final levelLibrary = LevelLibrary(bundledLevels);
    final mixerHost = SoLoudMixerHost();
    const skin = placeholderSkin;
    return AppComposition._(
      logger: logger,
      brand: defaultBrand,
      skin: skin,
      mixerHost: mixerHost,
      uiAudio: SoLoudUiAudio(host: mixerHost, sounds: skin.ui, logger: logger),
      levelLibrary: levelLibrary,
      progress: LevelProgressStore(
        repository: SharedPreferencesLevelProgressRepository(preferences),
        library: levelLibrary,
        logger: logger,
      ),
      onboarding: OnboardingStore(
        repository: SharedPreferencesOnboardingRepository(preferences),
        logger: logger,
      ),
      levelRepository: bundledLevels,
      settingsRepository: SharedPreferencesGameplaySettingsRepository(
        preferences,
      ),
    );
  }

  final AppLogger logger;
  final AppBrand brand;
  final GameSkin skin;
  final LevelLibrary levelLibrary;
  final LevelProgressStore progress;
  final OnboardingStore onboarding;
  final UiAudio uiAudio;
  final SoLoudMixerHost _mixerHost;

  /// Decoded skin art shared by menus and the stage; null until loaded.
  final ValueNotifier<StageArt?> stageArt = ValueNotifier(null);
  final RhythmLevelRepository _levelRepository;
  final GameplaySettingsRepository _settingsRepository;

  late final AppStartup startup = AppStartup(
    warmUp: () async {
      await Future.wait([
        levelLibrary.load(),
        progress.load(),
        onboarding.load(),
        uiAudio.preload(),
        _loadStageArt(),
      ]);
    },
  );

  /// Art is decoration for menus: a failure is logged and menus fall back.
  Future<void> _loadStageArt() async {
    try {
      stageArt.value = await StageArt.load(skin.stage);
    } catch (error, stackTrace) {
      logger.error(
        'Could not decode stage art for menus.',
        error: error,
        stackTrace: stackTrace,
      );
    }
  }

  /// Playtest build: every available level and mode is open. Set
  /// `unlockAll` to false to enforce the unlock rules again.
  static const unlockPolicy = LevelUnlockPolicy(unlockAll: true);

  bool isLevelPlayable(LevelId id, GameMode mode) {
    final entry = levelLibrary.catalog?.entryFor(id);
    return entry != null &&
        unlockPolicy.isModeOpen(entry, mode, progress.progress.value);
  }

  /// Only brand-new players are sent through the onboarding automatically;
  /// anyone with progress already knows the game.
  bool shouldOnboard() =>
      !onboarding.isCompleted && progress.progress.value.isEmpty;

  LevelSelectViewModel createLevelSelectViewModel() => LevelSelectViewModel(
    catalog: levelLibrary.catalog!,
    progress: progress.progress,
    unlockPolicy: unlockPolicy,
  );

  GameplayViewModel createGameplayViewModel(LevelId levelId, GameMode mode) {
    final audio = SoLoudRhythmAudioEngine(_mixerHost, skin.sounds);
    return GameplayViewModel(
      levelId: levelId,
      level: levelLibrary.catalog?.entryFor(levelId),
      mode: mode,
      preparer: GameplayLevelPreparer(
        levelRepository: _levelRepository,
        audio: audio,
        settingsRepository: _settingsRepository,
        logger: logger,
      ),
      audio: audio,
      outro: LevelOutro(
        levelId: levelId,
        mode: mode,
        audio: audio,
        resultRecorder: progress,
        logger: logger,
      ),
      logger: logger,
    );
  }
}
