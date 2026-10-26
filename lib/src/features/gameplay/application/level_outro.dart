import 'dart:async';

import '../../../core/diagnostics/app_logger.dart';
import '../../levels/domain/game_mode.dart';
import '../../levels/domain/level_id.dart';
import '../../progress/application/level_progress_store.dart';
import '../domain/performance_review.dart';
import 'gameplay_run.dart';
import 'ports/rhythm_audio_engine.dart';
import 'song_end_signal.dart';

/// What a finished run amounted to.
final class LevelOutcome {
  const LevelOutcome({required this.review, this.recorded});

  final PerformanceReview review;

  /// Progress changes caused by the result; null without a recorder, or
  /// when recording failed.
  final RecordedResult? recorded;
}

/// End-of-level sequence: judge the run, record the result, then hold the
/// celebration until the song's outro is over.
final class LevelOutro {
  const LevelOutro({
    required this._levelId,
    required this._audio,
    required this._logger,
    this._mode = GameMode.normal,
    this._resultRecorder,
  });

  /// Shortest time the clear celebration stays up. It starts right after the
  /// last vegetable, over the musical outro, and gives way to the results once
  /// the song has ended (bounded by the chart end).
  static const celebrationDuration = Duration(milliseconds: 2400);

  /// Whatever is left of the song fades out under the results rather than
  /// cutting off.
  static const songFadeOut = Duration(milliseconds: 600);

  final LevelId _levelId;
  final GameMode _mode;
  final RhythmAudioEngine _audio;
  final AppLogger _logger;
  final LevelResultRecorder? _resultRecorder;

  /// Closes [run] at [position]. A result that cannot be recorded is logged
  /// and the level still ends normally.
  LevelOutcome conclude(GameplayRun run, Duration position) {
    _audio.stopLongPull();
    final review = run.finish(position);
    RecordedResult? recorded;
    try {
      recorded = _resultRecorder?.record(_levelId, _mode, review.result);
    } catch (error, stackTrace) {
      _logger.error(
        'Could not record the level result.',
        error: error,
        stackTrace: stackTrace,
      );
    }
    return LevelOutcome(review: review, recorded: recorded);
  }

  /// Starts the fanfare now and completes once the celebration may give way
  /// to the results: after [celebrationDuration] and the end of the song,
  /// waiting at most [outro] for a song that never reports its end.
  Future<void> celebrate(SongEndSignal songEnd, {required Duration outro}) {
    _audio.playClearCelebration();
    return Future.wait([
      Future<void>.delayed(celebrationDuration),
      songEnd.wait(timeout: outro),
    ]);
  }

  /// Silences whatever is left of the song once the results are due.
  void end() => unawaited(_audio.stopSong(fadeOut: songFadeOut));
}
