import '../../../core/diagnostics/app_logger.dart';
import '../../levels/application/rhythm_level_repository.dart';
import '../../levels/domain/level_id.dart';
import '../../levels/domain/rhythm_chart.dart';
import '../../levels/domain/rhythm_level.dart';
import '../../settings/application/gameplay_settings_repository.dart';
import '../../settings/domain/gameplay_settings.dart';
import 'gameplay_failure.dart';
import 'ports/rhythm_audio_engine.dart';

/// Everything a level needs before its first run can start.
final class PreparedGameplay {
  const PreparedGameplay({required this.chart, required this.settings});

  final RhythmChart chart;
  final GameplaySettings settings;
}

/// Loads settings and the level package, then readies the audio engine.
///
/// Settings are optional: a failed read is logged and defaults are used. A
/// level or audio problem surfaces as a typed [GameplayFailure].
final class GameplayLevelPreparer {
  const GameplayLevelPreparer({
    required this._levelRepository,
    required this._audio,
    required this._settingsRepository,
    required this._logger,
  });

  final RhythmLevelRepository _levelRepository;
  final RhythmAudioEngine _audio;
  final GameplaySettingsRepository _settingsRepository;
  final AppLogger _logger;

  /// Returns null when [isCancelled] turns true between steps, so a screen
  /// that was closed while loading never touches the audio engine.
  Future<PreparedGameplay?> prepare(
    LevelId levelId, {
    required bool Function() isCancelled,
  }) async {
    final settings = await _loadSettings();

    final RhythmLevel level;
    try {
      level = await _levelRepository.load(levelId);
    } catch (error, stackTrace) {
      throw LevelLoadFailure(error, stackTrace);
    }
    if (isCancelled()) return null;

    try {
      await _audio.prepare(level);
    } catch (error, stackTrace) {
      throw AudioPreparationFailure(error, stackTrace);
    }
    if (isCancelled()) return null;

    return PreparedGameplay(chart: level.chart, settings: settings);
  }

  Future<GameplaySettings> _loadSettings() async {
    try {
      return await _settingsRepository.load();
    } catch (error, stackTrace) {
      _logger.error(
        'Could not load gameplay settings; using defaults.',
        error: error,
        stackTrace: stackTrace,
      );
      return const GameplaySettings();
    }
  }
}
