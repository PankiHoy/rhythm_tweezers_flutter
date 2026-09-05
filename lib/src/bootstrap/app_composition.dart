import '../data/riq/riq_chart_loader.dart';
import '../presentation/game/game_controller.dart';
import '../services/audio/rhythm_audio_engine.dart';

typedef GameControllerFactory = GameController Function();

/// The only place where application ports are bound to production adapters.
class AppComposition {
  const AppComposition();

  GameController createGameController() => GameController(
    chartSource: const RiqChartLoader(),
    audio: SoLoudRhythmAudioEngine(),
  );
}
