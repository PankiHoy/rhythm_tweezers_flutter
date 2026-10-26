import 'dart:async';

import 'package:audio_session/audio_session.dart';
import 'package:flutter_soloud/flutter_soloud.dart';

import '../../core/skin/game_skin.dart';
import '../../features/gameplay/application/ports/rhythm_audio_engine.dart';
import '../../features/gameplay/domain/count_in_plan.dart';
import '../../features/levels/domain/rhythm_chart.dart';
import '../../features/levels/domain/rhythm_level.dart';
import 'pluck_tone_voice.dart';
import 'rhythm_audio_clock.dart';
import 'rhythm_audio_schedule.dart';
import 'soloud_gameplay_sounds.dart';
import 'soloud_mixer_host.dart';

/// One native mixer and one native clock for music and every sound effect.
///
/// Automatic sounds are submitted ahead of time with absolute engine times.
/// Flutter frames only render the game and never decide when those sounds fire.
final class SoLoudRhythmAudioEngine implements RhythmAudioEngine {
  SoLoudRhythmAudioEngine(this._host, this._kit)
    : assert(_kit.perfectPlucks.isNotEmpty);

  static const _maximumPreScheduledEvents = 900;
  static const _minimumScheduleLead = Duration(milliseconds: 120);
  static const _scheduleHorizon = Duration(seconds: 8);
  static const _scheduleRefresh = Duration(seconds: 2);

  /// Voices kept free for input sounds on top of the scheduled ones.
  static const _reactiveVoiceHeadroom = 32;
  static const _cheerDelay = Duration(milliseconds: 180);

  // Mix levels relative to the song at 1.0.
  static const _songVolume = 1.0;
  static const _hairSetVolume = 1.8;
  static const _longHairSetVolume = 2.0;
  static const _sectionEndVolume = 3.6;
  static const _longPullVolume = 2.6;
  static const _longReleaseVolume = 1.4;
  static const _perfectPluckVolume = 1.0;
  static const _nearPluckVolume = 2.0;
  static const _countInVolume = 1.1;
  static const _fanfareVolume = 1.2;
  static const _cheerVolume = 0.9;

  final SoLoudMixerHost _host;
  final SoundKit _kit;
  final StreamController<RhythmPlaybackState> _processing =
      StreamController.broadcast();
  final StreamController<void> _interruptions = StreamController.broadcast();
  final List<StreamSubscription<Object?>> _subscriptions = [];
  final Set<SoundHandle> _automaticHandles = {};

  // Reassigned when a failed prepare is retried.
  late RhythmChart _chart;
  late RhythmAudioSchedule _schedule;
  SoLoudGameplaySounds? _loadedSounds;

  SoundHandle? _songHandle;
  SoundHandle? _longPullHandle;
  SoundHandle? _longReleaseHandle;
  Timer? _scheduleTimer;
  Duration _pausedPosition = Duration.zero;
  RhythmAudioClockAnchor _clockAnchor = const RhythmAudioClockAnchor(
    engineTime: Duration.zero,
    songPosition: Duration.zero,
  );
  Duration _oneShotDuration = const Duration(milliseconds: 100);
  int _scheduleCursor = 0;
  int _runGeneration = 0;
  bool _prepared = false;
  bool _disposed = false;

  SoLoud get _mixer => _host.mixer;

  /// Valid between a completed [prepare] and [dispose]. Input sounds check
  /// [_loadedSounds] themselves, because a late tap may outlive the level.
  SoLoudGameplaySounds get _sounds => _loadedSounds!;

  @override
  Duration get position {
    final handle = _songHandle;
    if (!_prepared || handle == null) return _pausedPosition;
    final clockPosition = _clockAnchor.songPositionAt(_mixer.getEngineTime());
    if (clockPosition >= _chart.duration) return _chart.duration;
    return clockPosition;
  }

  @override
  Stream<RhythmPlaybackState> get processingStateStream => _processing.stream;

  @override
  Stream<void> get interruptionStream => _interruptions.stream;

  @override
  Future<void> prepare(RhythmLevel level) async {
    if (_prepared) return;
    final chart = level.chart;
    _chart = chart;
    _schedule = RhythmAudioSchedule.fromChart(chart);
    _oneShotDuration = chart.shortestTickDuration;

    try {
      await _host.ensureInitialized();
      final session = await AudioSession.instance;
      _subscriptions
        ..add(
          session.interruptionEventStream
              .where((event) => event.begin)
              .listen((_) => _interruptions.add(null)),
        )
        ..add(
          session.becomingNoisyEventStream.listen(
            (_) => _interruptions.add(null),
          ),
        );

      final requiredVoices = _schedule.events.length + _reactiveVoiceHeadroom;
      _mixer.setMaxActiveVoiceCount(requiredVoices.clamp(64, 1023));

      final sounds = _loadedSounds = await SoLoudGameplaySounds.load(
        _mixer,
        _kit,
        level.audioSource,
      );
      _subscriptions.add(
        sounds.song.soundEvents.listen((event) {
          if (event.event != SoundEventType.handleIsNoMoreValid ||
              event.handle != _songHandle) {
            return;
          }
          _songHandle = null;
          _pausedPosition = _chart.duration;
          _processing.add(RhythmPlaybackState.completed);
        }),
      );
      for (final source in sounds.effects) {
        _subscriptions.add(
          source.soundEvents.listen((event) {
            if (event.event == SoundEventType.handleIsNoMoreValid) {
              _automaticHandles.remove(event.handle);
            }
          }),
        );
      }
      _prepared = true;
    } catch (_) {
      for (final subscription in _subscriptions) {
        await subscription.cancel();
      }
      _subscriptions.clear();
      await _disposeSources();
      rethrow;
    }
  }

  @override
  Future<void> startSong({
    Duration lead = Duration.zero,
    CountInPlan? countIn,
  }) => _restartAt(Duration.zero, lead: lead, countIn: countIn);

  @override
  Future<void> pauseSong({Duration fadeOut = Duration.zero}) async {
    if (!_prepared) return;
    _runGeneration++;
    _pausedPosition = position;
    await _stopRun(resetPosition: false, songFadeOut: fadeOut);
  }

  @override
  Future<void> resumeSong({
    Duration lead = Duration.zero,
    CountInPlan? countIn,
  }) => _restartAt(_pausedPosition, lead: lead, countIn: countIn);

  @override
  Future<void> stopSong({Duration fadeOut = Duration.zero}) async {
    _runGeneration++;
    await _stopRun(resetPosition: true, songFadeOut: fadeOut);
  }

  Future<void> _restartAt(
    Duration fromPosition, {
    required Duration lead,
    CountInPlan? countIn,
  }) async {
    if (!_prepared || _disposed) return;
    final generation = ++_runGeneration;
    await _stopRun(resetPosition: false);
    if (generation != _runGeneration || _disposed) return;
    _pausedPosition = fromPosition;
    final effectiveLead = lead < _minimumScheduleLead
        ? _minimumScheduleLead
        : lead;
    _clockAnchor = RhythmAudioClockAnchor(
      engineTime: _mixer.getEngineTime() + effectiveLead,
      songPosition: fromPosition,
    );

    final handle = _mixer.playScheduled(
      _sounds.song,
      _clockAnchor.engineTime,
      volume: _songVolume,
    );
    _mixer.seek(handle, fromPosition);
    _songHandle = handle;
    if (countIn != null) _scheduleCountIn(countIn);

    _scheduleCursor = _schedule.firstIndexAfter(fromPosition);
    if (_schedule.events.length <= _maximumPreScheduledEvents) {
      _fillSchedule(through: _chart.duration);
    } else {
      _fillSchedule(through: fromPosition + _scheduleHorizon);
      _scheduleTimer = Timer.periodic(
        _scheduleRefresh,
        (_) => _fillSchedule(through: position + _scheduleHorizon),
      );
    }

    // Scheduling work consumes part of the lead. Wait only until the absolute
    // anchor, not for the whole lead again, so GO cannot start late.
    final remaining = _clockAnchor.engineTime - _mixer.getEngineTime();
    if (remaining > Duration.zero) await Future<void>.delayed(remaining);
  }

  void _fillSchedule({required Duration through}) {
    final songHandle = _songHandle;
    if (songHandle == null || !_mixer.getIsValidVoiceHandle(songHandle)) return;
    while (_scheduleCursor < _schedule.events.length) {
      final event = _schedule.events[_scheduleCursor];
      if (event.position > through) break;
      final (source, volume) = switch (event.type) {
        RhythmAudioEventType.hairSet => (_sounds.hairSet, _hairSetVolume),
        RhythmAudioEventType.longHairSet => (
          _sounds.longHairSet,
          _longHairSetVolume,
        ),
        RhythmAudioEventType.sectionEnd => (
          _sounds.sectionEnd,
          _sectionEndVolume,
        ),
      };
      final handle = _mixer.playScheduled(
        source,
        _engineTimeForSongPosition(event.position),
        duration: event.duration,
        volume: volume,
      );
      _automaticHandles.add(handle);
      _scheduleCursor++;
    }
  }

  Duration _engineTimeForSongPosition(Duration songPosition) =>
      _clockAnchor.engineTimeAt(songPosition);

  @override
  void startLongPull({required Duration releasePosition}) {
    final sounds = _loadedSounds;
    if (sounds == null) return;
    stopLongPull();
    final pull = _mixer.play(
      sounds.longPull,
      volume: _longPullVolume,
      looping: true,
    );
    final releaseAt = _engineTimeForSongPosition(releasePosition);
    _mixer.stopScheduled(pull, releaseAt);
    _longPullHandle = pull;
    final release = _mixer.playScheduled(
      sounds.longRelease,
      releaseAt,
      duration: _tickDurationAt(releasePosition),
      volume: _longReleaseVolume,
    );
    _longReleaseHandle = release;
    _automaticHandles
      ..add(pull)
      ..add(release);
  }

  @override
  void stopLongPull() {
    final pull = _longPullHandle;
    final release = _longReleaseHandle;
    _longPullHandle = null;
    _longReleaseHandle = null;
    if (pull != null) {
      _automaticHandles.remove(pull);
      unawaited(_mixer.stop(pull));
    }
    if (release != null) {
      _automaticHandles.remove(release);
      unawaited(_mixer.stop(release));
    }
  }

  @override
  void playPerfectPluck({required int toneIndex}) {
    final plucks = _loadedSounds?.perfectPlucks;
    if (plucks == null) return;
    final voice = pluckToneVoiceFor(toneIndex, sampleCount: plucks.length);
    _playReactive(plucks[voice.sampleIndex], volume: _perfectPluckVolume);
  }

  @override
  void playNearPluck() {
    final sounds = _loadedSounds;
    if (sounds == null) return;
    _playReactive(sounds.nearPluck, volume: _nearPluckVolume);
  }

  /// READY and GO sit on the song's beat grid, relative to the start anchor.
  /// They join the automatic handles, so a pause mid-count-in cancels them.
  void _scheduleCountIn(CountInPlan plan) {
    final start = _clockAnchor.engineTime;
    final now = _mixer.getEngineTime();
    for (final (source, before) in [
      (_sounds.countInReady, plan.readyBeforeStart),
      (_sounds.countInGo, plan.goBeforeStart),
    ]) {
      final at = start - before;
      if (at < now) continue;
      _automaticHandles.add(
        _mixer.playScheduled(source, at, volume: _countInVolume),
      );
    }
  }

  @override
  void playClearCelebration() {
    if (!_prepared || _disposed) return;
    _mixer
      ..play(_sounds.clearedFanfare, volume: _fanfareVolume)
      ..playScheduled(
        _sounds.cheer,
        _mixer.getEngineTime() + _cheerDelay,
        volume: _cheerVolume,
      );
  }

  /// Input sounds belong to the tap, not to the run: they stop themselves
  /// after one tick, and a pause or resume right after the tap never cuts
  /// them off.
  void _playReactive(AudioSource source, {required double volume}) {
    final handle = _mixer.play(source, volume: volume);
    _mixer.stopScheduled(handle, _mixer.getEngineTime() + _oneShotDuration);
  }

  Duration _tickDurationAt(Duration songPosition) {
    final beat = _chart.timeline.beatAt(songPosition);
    return _chart.timeline.durationAtBeat(beat + _chart.tickBeats) -
        songPosition;
  }

  /// Stops everything the run scheduled. The song alone may fade out over
  /// [songFadeOut]; it stops itself once silent.
  Future<void> _stopRun({
    required bool resetPosition,
    Duration songFadeOut = Duration.zero,
  }) async {
    _scheduleTimer?.cancel();
    _scheduleTimer = null;
    final song = _songHandle;
    final handles = <SoundHandle>{..._automaticHandles};
    _songHandle = null;
    _longPullHandle = null;
    _longReleaseHandle = null;
    _automaticHandles.clear();
    if (song != null) {
      if (songFadeOut > Duration.zero && _mixer.getIsValidVoiceHandle(song)) {
        _mixer
          ..fadeVolume(song, 0, songFadeOut)
          ..scheduleStop(song, songFadeOut);
      } else {
        handles.add(song);
      }
    }
    await Future.wait(handles.map(_mixer.stop));
    if (resetPosition) _pausedPosition = Duration.zero;
  }

  @override
  Future<void> dispose() async {
    if (_disposed) return;
    _disposed = true;
    _runGeneration++;
    if (_prepared) await _stopRun(resetPosition: true);
    for (final subscription in _subscriptions) {
      await subscription.cancel();
    }
    await _processing.close();
    await _interruptions.close();
    await _disposeSources();
  }

  /// Frees only this level's sources; the shared mixer stays up for menus.
  Future<void> _disposeSources() async {
    final sounds = _loadedSounds;
    _loadedSounds = null;
    await sounds?.dispose(_mixer);
  }
}
