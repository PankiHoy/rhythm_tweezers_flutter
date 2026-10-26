import 'dart:async';

import 'package:rhythm_tweezers/src/core/diagnostics/app_logger.dart';
import 'package:rhythm_tweezers/src/features/gameplay/application/gameplay_clock.dart';
import 'package:rhythm_tweezers/src/features/gameplay/application/ports/rhythm_audio_engine.dart';
import 'package:rhythm_tweezers/src/features/gameplay/domain/count_in_plan.dart';
import 'package:rhythm_tweezers/src/features/levels/application/rhythm_level_repository.dart';
import 'package:rhythm_tweezers/src/features/levels/domain/game_mode.dart';
import 'package:rhythm_tweezers/src/features/levels/domain/level_id.dart';
import 'package:rhythm_tweezers/src/features/levels/domain/rhythm_chart.dart';
import 'package:rhythm_tweezers/src/features/levels/domain/rhythm_level.dart';
import 'package:rhythm_tweezers/src/features/progress/application/level_progress_store.dart';
import 'package:rhythm_tweezers/src/features/progress/domain/level_result.dart';
import 'package:rhythm_tweezers/src/features/settings/application/gameplay_settings_repository.dart';
import 'package:rhythm_tweezers/src/features/settings/domain/gameplay_settings.dart';

final class FakeLevelRepository implements RhythmLevelRepository {
  FakeLevelRepository(this.chart);

  final RhythmChart chart;
  int loadCount = 0;

  /// Thrown by the next [load] only.
  Object? nextError;

  @override
  Future<RhythmLevel> load(LevelId id) async {
    loadCount++;
    if (nextError case final error?) {
      nextError = null;
      // Tests inject arbitrary failures, including non-Error objects.
      // ignore: only_throw_errors
      throw error;
    }
    return RhythmLevel(
      id: id,
      chart: chart,
      audioSource: const BundledLevelAudioSource('test-song'),
    );
  }
}

final class FakeSettingsRepository implements GameplaySettingsRepository {
  FakeSettingsRepository([this.settings = const GameplaySettings()]);

  GameplaySettings settings;
  Object? loadError;

  @override
  Future<GameplaySettings> load() async {
    if (loadError case final error?) {
      // ignore: only_throw_errors
      throw error;
    }
    return settings;
  }

  @override
  Future<void> save(GameplaySettings settings) async {
    this.settings = settings;
  }
}

/// A clock the test advances by hand.
final class ManualClock implements MonotonicClock {
  @override
  Duration elapsed = Duration.zero;

  @override
  void reset() {}

  @override
  void start() {}

  @override
  void stop() {}
}

final class FakeResultRecorder implements LevelResultRecorder {
  final calls = <(LevelId, GameMode, LevelResult)>[];
  RecordedResult? lastResult;
  Object? error;

  @override
  RecordedResult record(LevelId id, GameMode mode, LevelResult result) {
    if (error case final error?) {
      // ignore: only_throw_errors
      throw error;
    }
    calls.add((id, mode, result));
    return lastResult = RecordedResult(
      result: result,
      isNewBest: true,
      newlyUnlocked: const [],
    );
  }
}

final class RecordingLogger implements AppLogger {
  final errors = <String>[];

  @override
  void error(String message, {Object? error, StackTrace? stackTrace}) =>
      errors.add(message);

  @override
  void info(String message) {}
}

/// Audio engine that records what gameplay asked of it and lets the test
/// place the song head.
final class FakeRhythmAudioEngine implements RhythmAudioEngine {
  final StreamController<RhythmPlaybackState> _processing =
      StreamController.broadcast();
  final StreamController<void> _interruptions = StreamController.broadcast();

  Duration _position = Duration.zero;
  int positionReadCount = 0;
  int pauseCount = 0;
  int prepareCount = 0;
  int resumeCount = 0;
  int startCount = 0;
  int stopCount = 0;
  int celebrations = 0;
  int nearPlucks = 0;
  int longPullStops = 0;
  final perfectPluckTones = <int>[];
  final longPullReleases = <Duration>[];
  Duration? lastLead;
  CountInPlan? lastCountIn;
  Duration lastPauseFade = Duration.zero;
  Duration lastStopFade = Duration.zero;

  Object? prepareError;
  bool disposed = false;

  @override
  Duration get position {
    positionReadCount++;
    return _position;
  }

  set position(Duration value) => _position = value;

  void resetPositionReadCount() => positionReadCount = 0;

  @override
  Stream<RhythmPlaybackState> get processingStateStream => _processing.stream;

  @override
  Stream<void> get interruptionStream => _interruptions.stream;

  void interrupt() => _interruptions.add(null);

  void completeSong() => _processing.add(RhythmPlaybackState.completed);

  @override
  Future<void> prepare(RhythmLevel level) async {
    prepareCount++;
    if (prepareError case final error?) {
      // ignore: only_throw_errors
      throw error;
    }
  }

  @override
  Future<void> startSong({
    Duration lead = Duration.zero,
    CountInPlan? countIn,
  }) async {
    startCount++;
    lastLead = lead;
    lastCountIn = countIn;
    await Future<void>.delayed(lead);
    position = Duration.zero;
  }

  @override
  Future<void> pauseSong({Duration fadeOut = Duration.zero}) async {
    pauseCount++;
    lastPauseFade = fadeOut;
  }

  @override
  Future<void> resumeSong({
    Duration lead = Duration.zero,
    CountInPlan? countIn,
  }) async {
    lastLead = lead;
    lastCountIn = countIn;
    await Future<void>.delayed(lead);
    resumeCount++;
  }

  @override
  Future<void> stopSong({Duration fadeOut = Duration.zero}) async {
    stopCount++;
    lastStopFade = fadeOut;
    position = Duration.zero;
  }

  @override
  void startLongPull({required Duration releasePosition}) =>
      longPullReleases.add(releasePosition);

  @override
  void stopLongPull() => longPullStops++;

  @override
  void playNearPluck() => nearPlucks++;

  @override
  void playPerfectPluck({required int toneIndex}) =>
      perfectPluckTones.add(toneIndex);

  @override
  void playClearCelebration() => celebrations++;

  @override
  Future<void> dispose() async {
    disposed = true;
    await _processing.close();
    await _interruptions.close();
  }
}
