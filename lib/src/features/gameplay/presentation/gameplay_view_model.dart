import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';

import '../../../core/diagnostics/app_logger.dart';
import '../../levels/application/rhythm_level_repository.dart';
import '../../levels/domain/level_id.dart';
import '../../levels/domain/rhythm_chart.dart';
import '../../levels/domain/rhythm_level.dart';
import '../../settings/application/gameplay_settings_repository.dart';
import '../../settings/domain/gameplay_settings.dart';
import '../application/gameplay_clock.dart';
import '../application/gameplay_failure.dart';
import '../application/ports/rhythm_audio_engine.dart';
import '../domain/cue_tone_sequence.dart';
import '../domain/game_session.dart';
import '../domain/remember_cover_sequence.dart';
import 'gameplay_state.dart';

typedef GameplayViewModelFactory = GameplayViewModel Function(LevelId levelId);

final class GameplayViewModel {
  factory GameplayViewModel({
    required LevelId levelId,
    required RhythmLevelRepository levelRepository,
    required RhythmAudioEngine audio,
    required GameplaySettingsRepository settingsRepository,
    required AppLogger logger,
    math.Random? random,
    GameplayClock? clock,
  }) => GameplayViewModel._(
    levelId,
    levelRepository,
    audio,
    settingsRepository,
    logger,
    random ?? math.Random(),
    clock ?? GameplayClock(),
  );

  GameplayViewModel._(
    this._levelId,
    this._levelRepository,
    this._audio,
    this._settingsRepository,
    this._logger,
    this._random,
    this._clock,
  );

  final LevelId _levelId;
  final RhythmLevelRepository _levelRepository;
  final RhythmAudioEngine _audio;
  final GameplaySettingsRepository _settingsRepository;
  final AppLogger _logger;
  final math.Random _random;
  final GameplayClock _clock;
  final ValueNotifier<GameplayUiState> _uiState = ValueNotifier(
    const GameplayUiState.loading(),
  );
  final _FrameSignal _frameSignal = _FrameSignal();

  RhythmChart? _chart;
  GameSession? _session;
  GameplaySettings _settings = const GameplaySettings();
  Duration _position = Duration.zero;
  double _beat = 0;

  ValueListenable<GameplayUiState> get uiState => _uiState;
  Listenable get frameRepaint => _frameSignal;
  GameplayPhase get phase => _uiState.value.phase;
  GameSessionView? get session => _session;
  Duration get position => _position;
  double get beat => _beat;
  String? get errorMessage => _uiState.value.failure?.message;
  String? get countIn => _uiState.value.countIn;

  @visibleForTesting
  void initializeForTesting(
    RhythmChart value, {
    GameplayPhase phase = GameplayPhase.playing,
    double beat = 0,
    GameplaySettings settings = const GameplaySettings(),
  }) {
    _chart = value;
    _settings = settings;
    _resetRuntime();
    _setUiState(phase);
    setBeatForTesting(beat);
  }

  @visibleForTesting
  void setBeatForTesting(double value) {
    _beat = value;
    final timeline = _chart?.timeline;
    if (timeline != null) _position = timeline.durationAtBeat(value);
  }

  StreamSubscription<RhythmPlaybackState>? _processingSubscription;
  StreamSubscription<void>? _interruptionSubscription;
  int _runToken = 0;
  int _nextPluckEffectSerial = 0;
  Duration? _lastReactionAt;
  PluckEffectEvent? _pluckEffectEvent;
  Duration? _sectionSmileAt;
  int? _smilingSectionIndex;
  Duration? _pincerCatchUpAt;
  double? _pincerCatchUpFromBeat;
  final Map<int, int> _sectionVegetableSkins = {};
  final Map<int, RhythmSection> _nextSectionByIndex = {};
  final Map<int, int> _lastCueIdBySection = {};
  final Map<int, int> _sectionPluckCounts = {};
  Map<int, RememberCoverMode> _rememberCoverModes = const {};
  Map<int, int> _cueToneSequence = const {};
  bool _pauseRequested = false;
  bool _songHasStarted = false;
  bool _disposed = false;
  Future<void>? _prepareOperation;

  Future<void> prepare() => _prepareOperation ??= _prepare();

  Future<void> retry() async {
    if (phase != GameplayPhase.error || _disposed) return;
    _prepareOperation = null;
    _setUiState(GameplayPhase.loading);
    await prepare();
  }

  Future<void> _prepare() async {
    try {
      try {
        _settings = await _settingsRepository.load();
      } catch (error, stackTrace) {
        _logger.error(
          'Could not load gameplay settings; using defaults.',
          error: error,
          stackTrace: stackTrace,
        );
      }

      late final RhythmLevel loadedLevel;
      try {
        loadedLevel = await _levelRepository.load(_levelId);
      } catch (error, stackTrace) {
        throw LevelLoadFailure(error, stackTrace);
      }
      if (_disposed) return;
      try {
        await _audio.prepare(loadedLevel);
      } catch (error, stackTrace) {
        throw AudioPreparationFailure(error, stackTrace);
      }
      if (_disposed) return;
      _chart = loadedLevel.chart;
      _processingSubscription = _audio.processingStateStream.listen((state) {
        if (state == RhythmPlaybackState.completed &&
            phase == GameplayPhase.playing) {
          _finish();
        }
      });
      _interruptionSubscription = _audio.interruptionStream.listen(
        (_) => unawaited(pause()),
      );
      if (_pauseRequested) {
        _resetRuntime();
        _setUiState(GameplayPhase.paused);
        return;
      }
      await _runIntro(reveal: true);
    } on GameplayFailure catch (failure, stackTrace) {
      if (_disposed) return;
      _logger.error(
        failure.message,
        error: failure.cause,
        stackTrace: failure.stackTrace ?? stackTrace,
      );
      _setUiState(GameplayPhase.error, failure: failure);
    } catch (error, stackTrace) {
      if (_disposed) return;
      final failure = LevelLoadFailure(error, stackTrace);
      _logger.error(failure.message, error: error, stackTrace: stackTrace);
      _setUiState(GameplayPhase.error, failure: failure);
    }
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
    _resetRuntime();
    if (_pauseRequested) {
      _setUiState(GameplayPhase.paused);
      return;
    }
    _setUiState(GameplayPhase.reveal);

    if (reveal) await Future<void>.delayed(const Duration(milliseconds: 750));
    await Future<void>.delayed(const Duration(milliseconds: 500));
    if (token != _runToken) return;

    _setUiState(GameplayPhase.ready, countIn: 'READY');
    await Future<void>.delayed(const Duration(milliseconds: 300));
    if (token != _runToken || _pauseRequested) return;

    _setUiState(GameplayPhase.ready, countIn: 'GO!');
    _songHasStarted = true;
    await _audio.startSong(lead: const Duration(milliseconds: 300));
    if (token != _runToken || _pauseRequested) {
      await _audio.pauseSong();
      return;
    }
    _clock.startFrom(_audio.position);
    _position = _audio.position;
    _beat = _chart!.timeline.beatAt(position);
    _setUiState(GameplayPhase.playing);
    _frameSignal.emit();
  }

  void _resetRuntime() {
    final loaded = _chart;
    if (loaded == null) return;
    _session = GameSession(loaded);
    _position = Duration.zero;
    _beat = 0;
    _clock.reset();
    _lastReactionAt = null;
    _pluckEffectEvent = null;
    _sectionSmileAt = null;
    _smilingSectionIndex = null;
    _pincerCatchUpAt = null;
    _pincerCatchUpFromBeat = null;
    _songHasStarted = false;
    _cueToneSequence = buildCueToneSequence(loaded);
    _rememberCoverModes = buildRememberCoverSequence(loaded, random: _random);
    _sectionPluckCounts.clear();
    _prepareWorkspaceSequence(loaded);
  }

  Future<void> pause() async {
    _pauseRequested = true;
    if (phase == GameplayPhase.paused ||
        phase == GameplayPhase.results ||
        phase == GameplayPhase.error) {
      return;
    }

    final token = ++_runToken;
    final loaded = _chart;
    if (phase == GameplayPhase.playing && loaded != null) {
      _position = _clock.estimatedPosition;
      _beat = loaded.timeline.beatAt(position);
    }
    _clock.stop();
    if (_session?.activeHold != null) {
      _session?.cancelActiveHold(position);
      _audio.stopLongPull();
    }
    _pincerCatchUpAt = null;
    _pincerCatchUpFromBeat = null;

    if (phase != GameplayPhase.loading) {
      _setUiState(GameplayPhase.paused);
    }

    if (!_songHasStarted) return;
    await _audio.pauseSong();
    if (token != _runToken || phase != GameplayPhase.paused) return;

    _position = _audio.position;
    _clock.reanchor(position);
    if (loaded != null) _beat = loaded.timeline.beatAt(position);
    _frameSignal.emit();
  }

  Future<void> resume() async {
    final loaded = _chart;
    if (phase != GameplayPhase.paused || loaded == null) return;

    _pauseRequested = false;
    final token = ++_runToken;
    _setUiState(GameplayPhase.ready, countIn: 'READY');
    await Future<void>.delayed(const Duration(milliseconds: 300));
    if (token != _runToken || _pauseRequested) return;

    _setUiState(GameplayPhase.ready, countIn: 'GO!');
    if (_songHasStarted) {
      await _audio.resumeSong(lead: const Duration(milliseconds: 300));
    } else {
      _songHasStarted = true;
      await _audio.startSong(lead: const Duration(milliseconds: 300));
    }
    if (token != _runToken || _pauseRequested) {
      await _audio.pauseSong();
      return;
    }

    _clock.resumeFrom(_audio.position);
    _position = _audio.position;
    _beat = loaded.timeline.beatAt(position);
    _setUiState(GameplayPhase.playing);
    _frameSignal.emit();
  }

  void onFrame() {
    final loaded = _chart;
    final activeSession = _session;
    if (phase != GameplayPhase.playing ||
        loaded == null ||
        activeSession == null) {
      return;
    }

    final audioPosition = _clock.needsAudioPosition ? _audio.position : null;
    _position = _clock.advance(audioPosition);
    _beat = loaded.timeline.beatAt(position);

    final completedHold = activeSession.completeHoldIfDue(position);
    if (completedHold != null) {
      final runtime = completedHold.cue!;
      final cue = runtime.cue;
      _recordPluck(cue);
      _lastReactionAt = runtime.releasePosition;
      _emitPluckEffect(cue: cue, jawBeat: cue.targetBeat, pullProgress: 1);
      _startSectionSmileIfLastHair(cue, _lastReactionAt!);
      _pincerCatchUpAt = runtime.releasePosition;
      _pincerCatchUpFromBeat = cue.targetBeat;
    }

    if (activeSession.expireMisses(position)) {
      _audio.stopLongPull();
    }
    if (beat >= loaded.endBeat) {
      _finish();
      return;
    }
    _frameSignal.emit();
  }

  void press() {
    final activeSession = _session;
    final loaded = _chart;
    if (phase != GameplayPhase.playing ||
        activeSession == null ||
        loaded == null) {
      return;
    }
    // Input is judged against the native song head, never a Flutter frame.
    final inputPosition = _audio.position;
    _position = inputPosition;
    _beat = loaded.timeline.beatAt(position);
    final judgement = activeSession.registerPress(
      _judgementPositionFor(inputPosition),
      eventPosition: inputPosition,
    );
    if (!judgement.matched) return;

    if (judgement.action == InputAction.holdStart) {
      _audio.startLongPull(releasePosition: judgement.cue!.releasePosition);
    } else {
      final cue = judgement.cue!.cue;
      _recordPluck(cue);
      if (judgement.grade == TimingGrade.perfect) {
        _audio.playPerfectPluck(toneIndex: _cueToneSequence[cue.id] ?? 0);
      } else {
        _audio.playNearPluck();
      }
      _lastReactionAt = position;
      _emitPluckEffect(cue: cue, jawBeat: beat, pullProgress: 0);
      _startSectionSmileIfLastHair(cue, position);
    }
    _frameSignal.emit();
  }

  void release() {
    final activeSession = _session;
    final loaded = _chart;
    if (phase != GameplayPhase.playing ||
        activeSession == null ||
        loaded == null) {
      return;
    }
    final inputPosition = _audio.position;
    _position = inputPosition;
    _beat = loaded.timeline.beatAt(position);
    final judgement = activeSession.registerRelease(
      _judgementPositionFor(inputPosition),
      eventPosition: inputPosition,
    );
    if (!judgement.matched) return;

    _audio.stopLongPull();
    _frameSignal.emit();
  }

  PluckEffectEvent? get pluckEffectEvent => _pluckEffectEvent;

  void _emitPluckEffect({
    required HairCue cue,
    required double jawBeat,
    required double pullProgress,
  }) {
    _pluckEffectEvent = PluckEffectEvent(
      serial: ++_nextPluckEffectSerial,
      cue: cue,
      jawBeat: jawBeat,
      pullProgress: pullProgress,
    );
  }

  void _finish() {
    if (phase == GameplayPhase.results) return;
    _clock.stop();
    _audio.stopLongPull();
    _session?.finish(position);
    _setUiState(GameplayPhase.results);
    _frameSignal.emit();
  }

  RhythmSection? get visibleSection => _chart?.sectionAt(beat);

  RhythmSection? get workspaceSection {
    final sections = _chart?.sections;
    if (sections == null || sections.isEmpty) return null;
    if (beat < sections.first.startBeat) return sections.first;

    var low = 0;
    var high = sections.length - 1;
    while (low < high) {
      final middle = low + ((high - low + 1) >> 1);
      if (sections[middle].startBeat <= beat) {
        low = middle;
      } else {
        high = middle - 1;
      }
    }
    return sections[low];
  }

  RhythmSection? get nextWorkspaceSection {
    final current = workspaceSection;
    return current == null ? null : _nextSectionByIndex[current.index];
  }

  double get sectionSlideProgress {
    final current = workspaceSection;
    if (current == null || nextWorkspaceSection == null) return 0;
    return (beat - (current.endBeat - 1)).clamp(0.0, 1.0);
  }

  int vegetableSkinForSection(int sectionIndex) =>
      _sectionVegetableSkins[sectionIndex] ?? 0;

  RememberCoverMode rememberCoverForSection(int sectionIndex) =>
      _rememberCoverModes[sectionIndex] ?? RememberCoverMode.none;

  double rememberCoverProgressFor(RhythmSection section) {
    if (rememberCoverForSection(section.index) == RememberCoverMode.none) {
      return 0;
    }
    final loaded = _chart;
    if (loaded == null) return 0;
    final entranceBeats = math.max(
      loaded.tickBeats,
      math.min(1.0, section.patternLength / 4),
    );
    final entranceStart = section.responseStartBeat - entranceBeats;
    return ((beat - entranceStart) / entranceBeats).clamp(0.0, 1.0);
  }

  void _prepareWorkspaceSequence(RhythmChart loaded) {
    _sectionVegetableSkins.clear();
    _nextSectionByIndex.clear();
    _lastCueIdBySection.clear();
    for (var index = 0; index < loaded.sections.length; index++) {
      final section = loaded.sections[index];
      _sectionVegetableSkins[section.index] = index % 3;
      if (section.hairs.isNotEmpty) {
        var lastCue = section.hairs.first;
        for (final candidate in section.hairs.skip(1)) {
          if (candidate.targetBeat > lastCue.targetBeat ||
              (candidate.targetBeat == lastCue.targetBeat &&
                  candidate.localIndex > lastCue.localIndex)) {
            lastCue = candidate;
          }
        }
        _lastCueIdBySection[section.index] = lastCue.id;
      }
      if (index + 1 < loaded.sections.length) {
        _nextSectionByIndex[section.index] = loaded.sections[index + 1];
      }
    }
  }

  /// The rhythm clock never pauses. Only the visual pincer is held on a curly
  /// hair, then eased back to the clock over one authored tick.
  double get pincerBeat {
    final activeHold = session?.activeHold;
    if (activeHold != null) return activeHold.cue.targetBeat;

    final started = _pincerCatchUpAt;
    final from = _pincerCatchUpFromBeat;
    if (started == null || from == null) return beat;
    final t = _pincerCatchUpProgress;
    if (t <= 0) return from;
    if (t >= 1) return beat;
    final eased = 1 - math.pow(1 - t, 3).toDouble();
    return from + (beat - from) * eased;
  }

  /// Radial pull is separate from travel along the beard. During a curly-hair
  /// hold the pincer keeps its authored horizontal position but pulls outward
  /// continuously from capture beat to release beat.
  double get longPullProgress {
    final activeHold = session?.activeHold;
    if (activeHold != null) {
      final cue = activeHold.cue;
      return ((beat - cue.targetBeat) / math.max(cue.holdBeats, 0.000001))
          .clamp(0.0, 1.0);
    }
    if (_pincerCatchUpAt != null) {
      return (1 - _pincerCatchUpProgress).clamp(0.0, 1.0);
    }
    return 0;
  }

  double get _pincerCatchUpProgress {
    final started = _pincerCatchUpAt;
    final loaded = _chart;
    if (started == null || loaded == null) return 1;
    final startedBeat = loaded.timeline.beatAt(started);
    return ((beat - startedBeat) / loaded.tickBeats).clamp(0.0, 1.0);
  }

  bool get pincerClosed {
    if (session?.activeHold != null) return true;
    final started = _lastReactionAt;
    final loaded = _chart;
    if (started == null || loaded == null) return false;
    final startedBeat = loaded.timeline.beatAt(started);
    final elapsedBeats = beat - startedBeat;
    return elapsedBeats >= 0 && elapsedBeats < loaded.tickBeats;
  }

  double get _onionReactionProgress {
    final started = _lastReactionAt;
    final timeline = _chart?.timeline;
    if (started == null || timeline == null) return 0;
    final startBeat = timeline.beatAt(started);
    final elapsedBeats = beat - startBeat;
    const reactionBeats = 0.5;
    if (elapsedBeats <= 0 || elapsedBeats >= reactionBeats) return 0;
    return elapsedBeats / reactionBeats;
  }

  double get sectionSmileProgress {
    final loaded = _chart;
    final section = visibleSection;
    final started = _sectionSmileAt;
    if (loaded == null ||
        section == null ||
        started == null ||
        section.index != _smilingSectionIndex) {
      return 0;
    }
    final elapsedBeats = beat - loaded.timeline.beatAt(started);
    if (elapsedBeats < 0) return 0;
    final transitionBeats = math.min(loaded.tickBeats, 1.0);
    return (elapsedBeats / transitionBeats).clamp(0.0, 1.0);
  }

  void _startSectionSmileIfLastHair(HairCue cue, Duration at) {
    if (cue.id != _lastCueIdBySection[cue.sectionIndex]) return;
    _sectionSmileAt = at;
    _smilingSectionIndex = cue.sectionIndex;
  }

  void _recordPluck(HairCue cue) {
    _sectionPluckCounts.update(
      cue.sectionIndex,
      (count) => count + 1,
      ifAbsent: () => 1,
    );
  }

  int get visibleSectionPluckCount {
    final section = visibleSection;
    return section == null ? 0 : _sectionPluckCounts[section.index] ?? 0;
  }

  double get onionLift {
    final progress = _onionReactionProgress;
    if (progress == 0) return 0;
    if (progress < 0.1) {
      final rise = progress / 0.1;
      return 16 * (1 - math.pow(1 - rise, 3).toDouble());
    }
    final settle = (progress - 0.1) / 0.9;
    return 16 * math.pow(1 - settle, 3).toDouble();
  }

  /// One normalized pulse used only to select authored face/eye sprites.
  double get faceReactionProgress {
    final progress = _onionReactionProgress;
    if (progress <= 0 || progress >= 1) return 0;
    return math.sin(progress * math.pi).clamp(0.0, 1.0);
  }

  String get resultTitle {
    final score = session?.score ?? 0;
    if (score >= 0.9) return 'SUPERB!';
    if (score >= 0.65) return 'OK';
    return 'TRY AGAIN';
  }

  Duration _judgementPositionFor(Duration audioPosition) {
    final calibrated = audioPosition + _settings.inputOffset;
    return calibrated.isNegative ? Duration.zero : calibrated;
  }

  void _setUiState(
    GameplayPhase phase, {
    String? countIn,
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
    _uiState.dispose();
  }
}

final class _FrameSignal extends ChangeNotifier {
  void emit() => notifyListeners();
}
