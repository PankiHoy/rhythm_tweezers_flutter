import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';

import '../../application/ports/rhythm_chart_source.dart';
import '../../domain/game/game_session.dart';
import '../../domain/rhythm/cue_tone_sequence.dart';
import '../../domain/rhythm/remember_cover_sequence.dart';
import '../../domain/rhythm/rhythm_chart.dart';
import '../../services/audio/rhythm_audio_engine.dart';

enum GamePhase { loading, reveal, ready, playing, paused, results, error }

@immutable
class PluckEffectEvent {
  const PluckEffectEvent({
    required this.serial,
    required this.cue,
    required this.jawBeat,
    required this.pullProgress,
  });

  final int serial;
  final HairCue cue;
  final double jawBeat;
  final double pullProgress;
}

class GameController extends ChangeNotifier {
  factory GameController({
    required RhythmChartSource chartSource,
    required RhythmAudioEngine audio,
    math.Random? random,
  }) => GameController._(chartSource, audio, random ?? math.Random());

  GameController._(this._chartSource, this._audio, this._random);

  final RhythmChartSource _chartSource;
  final RhythmAudioEngine _audio;
  final math.Random _random;
  final Stopwatch _clock = Stopwatch();

  GamePhase _phase = GamePhase.loading;
  RhythmChart? _chart;
  GameSession? _session;
  Duration _position = Duration.zero;
  double _beat = 0;
  String? _errorMessage;
  String? _countIn;

  GamePhase get phase => _phase;
  GameSessionView? get session => _session;
  Duration get position => _position;
  double get beat => _beat;
  String? get errorMessage => _errorMessage;
  String? get countIn => _countIn;

  @visibleForTesting
  void initializeForTesting(
    RhythmChart value, {
    GamePhase phase = GamePhase.playing,
    double beat = 0,
  }) {
    _chart = value;
    _resetRuntime();
    _phase = phase;
    setBeatForTesting(beat);
  }

  @visibleForTesting
  void setBeatForTesting(double value) {
    _beat = value;
    final timeline = _chart?.timeline;
    if (timeline != null) _position = timeline.durationAtBeat(value);
  }

  Duration _clockCorrection = Duration.zero;
  StreamSubscription<RhythmPlaybackState>? _processingSubscription;
  StreamSubscription<void>? _interruptionSubscription;
  int _frameCounter = 0;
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
  final Map<int, int> _sectionPluckCounts = {};
  Map<int, RememberCoverMode> _rememberCoverModes = const {};
  Map<int, int> _cueToneSequence = const {};
  bool _pauseRequested = false;
  bool _songHasStarted = false;
  bool _disposed = false;
  Future<void>? _prepareOperation;

  Future<void> prepare() => _prepareOperation ??= _prepare();

  Future<void> _prepare() async {
    try {
      final loaded = await _chartSource.load();
      if (_disposed) return;
      await _audio.prepare(loaded);
      if (_disposed) return;
      _chart = loaded;
      _processingSubscription = _audio.processingStateStream.listen((state) {
        if (state == RhythmPlaybackState.completed &&
            phase == GamePhase.playing) {
          _finish();
        }
      });
      _interruptionSubscription = _audio.interruptionStream.listen(
        (_) => unawaited(pause()),
      );
      if (_pauseRequested) {
        _resetRuntime();
        _phase = GamePhase.paused;
        notifyListeners();
        return;
      }
      await _runIntro(reveal: true);
    } catch (error) {
      if (_disposed) return;
      _errorMessage = error.toString();
      _phase = GamePhase.error;
      notifyListeners();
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
      _phase = GamePhase.paused;
      _countIn = null;
      notifyListeners();
      return;
    }
    _phase = GamePhase.reveal;
    _countIn = null;
    notifyListeners();

    if (reveal) await Future<void>.delayed(const Duration(milliseconds: 750));
    await Future<void>.delayed(const Duration(milliseconds: 500));
    if (token != _runToken) return;

    _phase = GamePhase.ready;
    _countIn = 'READY';
    notifyListeners();
    await Future<void>.delayed(const Duration(milliseconds: 300));
    if (token != _runToken || _pauseRequested) return;

    _countIn = 'GO!';
    notifyListeners();
    _songHasStarted = true;
    await _audio.startSong(lead: const Duration(milliseconds: 300));
    if (token != _runToken || _pauseRequested) {
      await _audio.pauseSong();
      return;
    }
    _clock
      ..reset()
      ..start();
    _clockCorrection = _audio.position;
    _position = _clockCorrection;
    _beat = _chart!.timeline.beatAt(position);
    _phase = GamePhase.playing;
    _countIn = null;
    notifyListeners();
  }

  void _resetRuntime() {
    final loaded = _chart;
    if (loaded == null) return;
    _session = GameSession(loaded);
    _position = Duration.zero;
    _beat = 0;
    _clockCorrection = Duration.zero;
    _frameCounter = 0;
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
    if (phase == GamePhase.paused ||
        phase == GamePhase.results ||
        phase == GamePhase.error) {
      return;
    }

    final token = ++_runToken;
    final loaded = _chart;
    if (phase == GamePhase.playing && loaded != null) {
      _position = _clock.elapsed + _clockCorrection;
      _beat = loaded.timeline.beatAt(position);
    }
    _clock.stop();
    _countIn = null;
    if (_session?.activeHold != null) {
      _session?.cancelActiveHold(position);
      _audio.stopLongPull();
    }
    _pincerCatchUpAt = null;
    _pincerCatchUpFromBeat = null;

    if (phase != GamePhase.loading) {
      _phase = GamePhase.paused;
      notifyListeners();
    }

    if (!_songHasStarted) return;
    await _audio.pauseSong();
    if (token != _runToken || phase != GamePhase.paused) return;

    _position = _audio.position;
    _clockCorrection = position - _clock.elapsed;
    if (loaded != null) _beat = loaded.timeline.beatAt(position);
    notifyListeners();
  }

  Future<void> resume() async {
    final loaded = _chart;
    if (phase != GamePhase.paused || loaded == null) return;

    _pauseRequested = false;
    final token = ++_runToken;
    _phase = GamePhase.ready;
    _countIn = 'READY';
    notifyListeners();
    await Future<void>.delayed(const Duration(milliseconds: 300));
    if (token != _runToken || _pauseRequested) return;

    _countIn = 'GO!';
    notifyListeners();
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

    _clockCorrection = _audio.position - _clock.elapsed;
    _clock.start();
    _position = _audio.position;
    _beat = loaded.timeline.beatAt(position);
    _phase = GamePhase.playing;
    _countIn = null;
    notifyListeners();
  }

  void onFrame() {
    final loaded = _chart;
    final activeSession = _session;
    if (phase != GamePhase.playing || loaded == null || activeSession == null) {
      return;
    }

    var nextPosition = _clock.elapsed + _clockCorrection;
    _frameCounter++;
    if (_frameCounter % 8 == 0) {
      final difference = _audio.position - nextPosition;
      final magnitude = difference.inMicroseconds.abs();
      if (magnitude < const Duration(milliseconds: 24).inMicroseconds) {
        _clockCorrection += _scaled(difference, 0.18);
      } else if (_audio.position > Duration.zero) {
        _clockCorrection += difference;
      }
      nextPosition = _clock.elapsed + _clockCorrection;
    }

    _position = nextPosition;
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

    final expired = activeSession.expireMisses(position);
    if (expired.any((runtime) => runtime.cue.isLong)) {
      _audio.stopLongPull();
    }
    if (beat >= loaded.endBeat) {
      _finish();
      return;
    }
    notifyListeners();
  }

  void press() {
    final activeSession = _session;
    final loaded = _chart;
    if (phase != GamePhase.playing || activeSession == null || loaded == null) {
      return;
    }
    // Input is judged against the native song head, never a Flutter frame.
    _position = _audio.position;
    _beat = loaded.timeline.beatAt(position);
    final judgement = activeSession.registerPress(position);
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
    notifyListeners();
  }

  void release() {
    final activeSession = _session;
    final loaded = _chart;
    if (phase != GamePhase.playing || activeSession == null || loaded == null) {
      return;
    }
    _position = _audio.position;
    _beat = loaded.timeline.beatAt(position);
    final judgement = activeSession.registerRelease(position);
    if (!judgement.matched) return;

    _audio.stopLongPull();
    notifyListeners();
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
    if (phase == GamePhase.results) return;
    _clock.stop();
    _audio.stopLongPull();
    _session?.finish(position);
    _phase = GamePhase.results;
    _countIn = null;
    notifyListeners();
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
    for (var index = 0; index < loaded.sections.length; index++) {
      final section = loaded.sections[index];
      _sectionVegetableSkins[section.index] = index % 3;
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
    final section = _chart?.sectionAt(cue.targetBeat);
    if (section == null || section.hairs.isEmpty) return;
    var lastCue = section.hairs.first;
    for (final candidate in section.hairs.skip(1)) {
      if (candidate.targetBeat > lastCue.targetBeat ||
          (candidate.targetBeat == lastCue.targetBeat &&
              candidate.localIndex > lastCue.localIndex)) {
        lastCue = candidate;
      }
    }
    if (cue.id != lastCue.id) return;
    _sectionSmileAt = at;
    _smilingSectionIndex = section.index;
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

  static Duration _scaled(Duration value, double factor) =>
      Duration(microseconds: (value.inMicroseconds * factor).round());

  @override
  void dispose() {
    _disposed = true;
    _runToken++;
    _clock.stop();
    unawaited(_processingSubscription?.cancel());
    unawaited(_interruptionSubscription?.cancel());
    unawaited(_audio.dispose());
    super.dispose();
  }
}
