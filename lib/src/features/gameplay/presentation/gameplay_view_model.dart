import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';

import '../../../core/diagnostics/app_logger.dart';
import '../../levels/domain/game_mode.dart';
import '../../levels/domain/level_catalog.dart';
import '../../levels/domain/level_id.dart';
import '../../levels/domain/rhythm_chart.dart';
import '../../progress/application/level_progress_store.dart';
import '../../settings/domain/gameplay_settings.dart';
import '../application/gameplay_clock.dart';
import '../application/gameplay_failure.dart';
import '../application/gameplay_level_preparer.dart';
import '../application/gameplay_run.dart';
import '../application/level_outro.dart';
import '../application/ports/rhythm_audio_engine.dart';
import '../application/song_end_signal.dart';
import '../domain/count_in_plan.dart';
import '../domain/game_session.dart';
import '../domain/mode_rules.dart';
import '../domain/performance_review.dart';
import 'gameplay_state.dart';
import 'stage/stage_scene.dart';

typedef GameplayViewModelFactory = GameplayViewModel Function(
  LevelId levelId,
  GameMode mode,
);

/// Drives one level screen through its phases: loading, count-in, play,
/// pause, celebration, and results.
///
/// Rules live in [GameplayRun], the picture in [StageScene], and the ending
/// in [LevelOutro]; this class only sequences them against the audio engine
/// and publishes coarse UI state.
final class GameplayViewModel {
  GameplayViewModel({
    required this._levelId,
    required this._preparer,
    required this._audio,
    required this._outro,
    required this._logger,
    this.level,
    this.mode = GameMode.normal,
    math.Random? random,
    GameplayClock? clock,
  }) : _rules = ModeRules.of(mode),
       _random = random ?? math.Random(),
       _clock = clock ?? GameplayClock();

  /// Scheduling headroom so READY is always placed in the audio clock's future.
  static const countInMargin = Duration(milliseconds: 120);

  /// The pause menu fades the music out quickly instead of clicking it off.
  static const pauseFadeOut = Duration(milliseconds: 60);

  static const _titleCardHold = Duration(milliseconds: 750);
  static const _revealHold = Duration(milliseconds: 500);

  final LevelId _levelId;

  /// Catalog metadata for the title card; null for ad-hoc levels.
  final LevelEntry? level;

  /// Difficulty of every run on this screen, retries included.
  final GameMode mode;
  final ModeRules _rules;
  final GameplayLevelPreparer _preparer;
  final RhythmAudioEngine _audio;
  final LevelOutro _outro;
  final AppLogger _logger;
  final math.Random _random;
  final GameplayClock _clock;
  final StageScene _stage = StageScene();
  final ValueNotifier<GameplayUiState> _uiState = ValueNotifier(
    const GameplayUiState.loading(),
  );
  final ValueNotifier<GameplayHudState> _hud = ValueNotifier(
    GameplayHudState.empty,
  );
  final _FrameSignal _frameSignal = _FrameSignal();

  RhythmChart? _chart;
  GameplaySettings _settings = const GameplaySettings();
  GameplayRun? _run;
  SongEndSignal _songEnd = SongEndSignal();
  LevelOutcome? _outcome;
  StreamSubscription<RhythmPlaybackState>? _processingSubscription;
  StreamSubscription<void>? _interruptionSubscription;
  Future<void>? _prepareOperation;
  int _runToken = 0;
  int? _hudWorkspaceIndex;
  bool _pauseRequested = false;
  bool _songHasStarted = false;
  bool _disposed = false;

  ValueListenable<GameplayUiState> get uiState => _uiState;
  ValueListenable<GameplayHudState> get hud => _hud;
  Listenable get frameRepaint => _frameSignal;
  StageScene get stage => _stage;
  GameplayPhase get phase => _uiState.value.phase;
  String? get errorMessage => _uiState.value.failure?.message;
  CountInCue? get countIn => _uiState.value.countIn;

  /// Available once the celebration starts.
  PerformanceReview? get review => _outcome?.review;

  /// Progress changes caused by the latest result, when a recorder is bound.
  RecordedResult? get recordedResult => _outcome?.recorded;

  @visibleForTesting
  void initializeForTesting(
    RhythmChart value, {
    GameplayPhase phase = GameplayPhase.playing,
    double beat = 0,
    GameplaySettings settings = const GameplaySettings(),
  }) {
    _chart = value;
    _settings = settings;
    _beginRun();
    _setUiState(phase);
    _stage.moveTo(value.timeline.durationAtBeat(beat), beat: beat);
  }

  Future<void> prepare() => _prepareOperation ??= _prepare();

  Future<void> retry() async {
    if (phase != GameplayPhase.error || _disposed) return;
    _prepareOperation = null;
    _setUiState(GameplayPhase.loading);
    await prepare();
  }

  Future<void> _prepare() async {
    try {
      final prepared = await _preparer.prepare(
        _levelId,
        isCancelled: () => _disposed,
      );
      if (prepared == null) return;
      _settings = prepared.settings;
      _chart = prepared.chart;
      // A retry after a late failure must not listen twice.
      unawaited(_processingSubscription?.cancel());
      unawaited(_interruptionSubscription?.cancel());
      _processingSubscription = _audio.processingStateStream.listen((state) {
        if (state != RhythmPlaybackState.completed) return;
        _songEnd.markEnded();
        if (phase == GameplayPhase.playing) _finish();
      });
      _interruptionSubscription = _audio.interruptionStream.listen(
        (_) => unawaited(pause()),
      );
      if (_pauseRequested) {
        _beginRun();
        _setUiState(GameplayPhase.paused);
        return;
      }
      await _runIntro(reveal: true);
    } on GameplayFailure catch (failure, stackTrace) {
      _fail(failure, failure.stackTrace ?? stackTrace);
    } catch (error, stackTrace) {
      _fail(LevelLoadFailure(error, stackTrace), stackTrace);
    }
  }

  void _fail(GameplayFailure failure, StackTrace stackTrace) {
    if (_disposed) return;
    _logger.error(
      failure.message,
      error: failure.cause,
      stackTrace: stackTrace,
    );
    _setUiState(GameplayPhase.error, failure: failure);
  }

  Future<void> replay() async {
    _pauseRequested = false;
    _runToken++;
    await _audio.stopSong();
    await _runIntro(reveal: false);
  }

  Future<void> _runIntro({required bool reveal}) async {
    final token = ++_runToken;
    _clock.stop();
    _beginRun();
    if (_pauseRequested) {
      _setUiState(GameplayPhase.paused);
      return;
    }
    _setUiState(GameplayPhase.reveal);

    if (reveal) await Future<void>.delayed(_titleCardHold);
    await Future<void>.delayed(_revealHold);
    if (token != _runToken) return;

    if (_pauseRequested) return;
    // READY/GO belongs to retries; a fresh level starts from its title card.
    await _countInAndPlay(token, from: null, countIn: !reveal);
    if (token != _runToken || _pauseRequested) {
      await _audio.pauseSong();
      return;
    }
    final position = _audio.position;
    _clock.startFrom(position);
    _enterPlay(position);
  }

  /// Replaces every piece of per-run state with a fresh one.
  void _beginRun() {
    final chart = _chart;
    if (chart == null) return;
    final run = _run = GameplayRun(chart, random: _random, rules: _rules);
    _clock.reset();
    _songHasStarted = false;
    _songEnd = SongEndSignal();
    _outcome = null;
    _stage.begin(run);
    _syncHud();
  }

  void _enterPlay(Duration position) {
    _stage.moveTo(position);
    _setUiState(GameplayPhase.playing);
    _frameSignal.emit();
  }

  Future<void> pause() async {
    _pauseRequested = true;
    if (phase == GameplayPhase.cleared) {
      // Nothing is left to play; just keep the outro out of the background.
      _songEnd.markEnded();
      unawaited(_audio.stopSong());
      return;
    }
    if (phase == GameplayPhase.paused ||
        phase == GameplayPhase.results ||
        phase == GameplayPhase.error) {
      return;
    }

    final token = ++_runToken;
    final run = _run;
    if (phase == GameplayPhase.playing && run != null) {
      _stage.moveTo(_clock.estimatedPosition);
    }
    _clock.stop();
    if (run?.session.activeHold != null) {
      run!.session.cancelActiveHold(_stage.position);
      _audio.stopLongPull();
    }
    _stage.cancelPincerCatchUp();

    if (phase != GameplayPhase.loading) {
      _setUiState(GameplayPhase.paused);
    }

    if (!_songHasStarted) return;
    await _audio.pauseSong(fadeOut: pauseFadeOut);
    if (token != _runToken || phase != GameplayPhase.paused) return;

    final position = _audio.position;
    _clock.reanchor(position);
    _stage.moveTo(position);
    _frameSignal.emit();
  }

  Future<void> resume() async {
    if (phase != GameplayPhase.paused || _run == null) return;

    _pauseRequested = false;
    final token = ++_runToken;
    await _countInAndPlay(
      token,
      from: _songHasStarted ? _stage.position : null,
    );
    if (token != _runToken || _pauseRequested) {
      await _audio.pauseSong();
      return;
    }

    final position = _audio.position;
    _clock.resumeFrom(position);
    _enterPlay(position);
  }

  /// Constant-size work per frame: one clock update, cue expiry, one repaint.
  void onFrame() {
    final run = _run;
    if (phase != GameplayPhase.playing || run == null) return;

    final position = _clock.advance(
      _clock.needsAudioPosition ? _audio.position : null,
    );
    _stage.moveTo(position);

    final completedHold = run.session.completeHoldIfDue(position);
    if (completedHold != null) _stage.longHairReleased(completedHold.cue!);

    if (run.session.expireMisses(position)) _audio.stopLongPull();
    if (run.isOverAt(position, _stage.beat)) {
      _finish();
      return;
    }
    _syncHud();
    _frameSignal.emit();
  }

  void press() {
    final run = _run;
    if (phase != GameplayPhase.playing || run == null) return;
    // Input is judged against the native song head, never a Flutter frame.
    final inputPosition = _audio.position;
    _stage
      ..moveTo(inputPosition)
      ..pincerSnapped();
    final judgement = run.session.registerPress(
      _settings.judgementPositionFor(inputPosition),
      eventPosition: inputPosition,
    );
    if (!judgement.matched) return;

    final runtime = judgement.cue!;
    if (judgement.action == InputAction.holdStart) {
      _audio.startLongPull(releasePosition: runtime.releasePosition);
    } else {
      final cue = runtime.cue;
      if (judgement.grade == TimingGrade.perfect) {
        _audio.playPerfectPluck(toneIndex: run.toneFor(cue));
      } else {
        _audio.playNearPluck();
      }
      _stage.shortHairPlucked(cue);
    }
    _frameSignal.emit();
  }

  void release() {
    final run = _run;
    if (phase != GameplayPhase.playing || run == null) return;
    final inputPosition = _audio.position;
    _stage.moveTo(inputPosition);
    final judgement = run.session.registerRelease(
      _settings.judgementPositionFor(inputPosition),
      eventPosition: inputPosition,
    );
    if (!judgement.matched) return;

    _audio.stopLongPull();
    _frameSignal.emit();
  }

  /// Starts (from == null) or resumes the song behind a beat-locked count-in.
  ///
  /// The voice cues are scheduled on the native audio timeline together with
  /// the song, so they stay on the beat; the READY/GO labels only follow them
  /// on Dart timers, which is fine for visuals.
  ///
  /// With [countIn] false the song simply starts after a short lead: the
  /// first run of a level opens straight from its title card.
  Future<void> _countInAndPlay(
    int token, {
    required Duration? from,
    bool countIn = true,
  }) async {
    final plan = countIn
        ? CountInPlan.forTimeline(_chart!.timeline, from: from ?? Duration.zero)
        : null;
    final lead = plan?.leadWithMargin(countInMargin) ?? countInMargin;
    _setUiState(GameplayPhase.ready);
    if (plan != null) {
      unawaited(_showCountInLabels(token, lead: lead, plan: plan));
    }
    if (from == null) {
      _songHasStarted = true;
      await _audio.startSong(lead: lead, countIn: plan);
    } else {
      await _audio.resumeSong(lead: lead, countIn: plan);
    }
  }

  Future<void> _showCountInLabels(
    int token, {
    required Duration lead,
    required CountInPlan plan,
  }) async {
    final cues = [
      (lead - plan.readyBeforeStart, CountInCue.ready),
      (lead - plan.goBeforeStart, CountInCue.go),
    ];
    var elapsed = Duration.zero;
    for (final (at, cue) in cues) {
      final wait = at - elapsed;
      if (wait > Duration.zero) await Future<void>.delayed(wait);
      elapsed = at;
      if (token != _runToken || phase != GameplayPhase.ready) return;
      _setUiState(GameplayPhase.ready, countIn: cue);
    }
  }

  void _finish() {
    final run = _run;
    if (run == null ||
        phase == GameplayPhase.results ||
        phase == GameplayPhase.cleared) {
      return;
    }
    _clock.stop();
    final position = _stage.position;
    _outcome = _outro.conclude(run, position);
    _setUiState(GameplayPhase.cleared);
    final celebration = _outro.celebrate(
      _songEnd,
      outro: run.chart.duration - position,
    );
    _frameSignal.emit();
    unawaited(_revealResultsAfter(celebration, token: ++_runToken));
  }

  Future<void> _revealResultsAfter(
    Future<void> celebration, {
    required int token,
  }) async {
    await celebration;
    if (token != _runToken || phase != GameplayPhase.cleared) return;
    _outro.end();
    _setUiState(GameplayPhase.results);
  }

  /// Publishes the vegetable counter only when the workspace section changes:
  /// one integer comparison per frame.
  void _syncHud() {
    final index = _stage.workspaceIndex;
    final total = _chart?.sections.length ?? 0;
    if (index == _hudWorkspaceIndex && _hud.value.total == total) return;
    _hudWorkspaceIndex = index;
    _hud.value = GameplayHudState(
      remaining: index == null ? total : total - index,
      total: total,
    );
  }

  void _setUiState(
    GameplayPhase phase, {
    CountInCue? countIn,
    GameplayFailure? failure,
  }) {
    if (_disposed) return;
    _uiState.value = GameplayUiState(
      phase: phase,
      countIn: countIn,
      failure: failure,
    );
  }

  void dispose() {
    if (_disposed) return;
    _disposed = true;
    _runToken++;
    _clock.stop();
    unawaited(_processingSubscription?.cancel());
    unawaited(_interruptionSubscription?.cancel());
    unawaited(_audio.dispose());
    _frameSignal.dispose();
    _hud.dispose();
    _uiState.dispose();
  }
}

final class _FrameSignal extends ChangeNotifier {
  void emit() => notifyListeners();
}
