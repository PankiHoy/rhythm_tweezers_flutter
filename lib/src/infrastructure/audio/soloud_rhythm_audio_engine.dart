import 'dart:async';

import 'package:audio_session/audio_session.dart';
import 'package:flutter_soloud/flutter_soloud.dart';

import '../../features/gameplay/application/ports/rhythm_audio_engine.dart';
import '../../features/levels/domain/rhythm_chart.dart';
import '../../features/levels/domain/rhythm_level.dart';
import 'pluck_tone_voice.dart';
import 'rhythm_audio_clock.dart';
import 'rhythm_audio_schedule.dart';

/// One native mixer and one native clock for music and every sound effect.
///
/// Automatic sounds are submitted ahead of time with absolute engine times.
/// Flutter frames only render the game and never decide when those sounds fire.
final class SoLoudRhythmAudioEngine implements RhythmAudioEngine {
  static const _maximumPreScheduledEvents = 900;
  static const _minimumScheduleLead = Duration(milliseconds: 120);
  static const _scheduleHorizon = Duration(seconds: 8);
  static const _scheduleRefresh = Duration(seconds: 2);

  final SoLoud _mixer = SoLoud.instance;
  final StreamController<RhythmPlaybackState> _processing =
      StreamController.broadcast();
  final StreamController<void> _interruptions = StreamController.broadcast();
  final List<StreamSubscription<Object?>> _subscriptions = [];
  final Set<SoundHandle> _automaticHandles = {};

  late final RhythmChart _chart;
  late final RhythmAudioSchedule _schedule;
  late final AudioSource _song;
  late final AudioSource _hairSet;
  late final AudioSource _longHairSet;
  late final AudioSource _longPull;
  late final AudioSource _longRelease;
  late final AudioSource _sectionEnd;
  late final List<AudioSource> _perfectPlucks;
  late final AudioSource _nearPluck;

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
      final session = await AudioSession.instance;
      await session.configure(
        const AudioSessionConfiguration(
          avAudioSessionCategory: AVAudioSessionCategory.soloAmbient,
          avAudioSessionMode: AVAudioSessionMode.defaultMode,
          androidAudioAttributes: AndroidAudioAttributes(
            contentType: AndroidAudioContentType.music,
            usage: AndroidAudioUsage.game,
          ),
          androidAudioFocusGainType: AndroidAudioFocusGainType.gain,
          androidWillPauseWhenDucked: true,
        ),
      );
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

      await _mixer.init(
        sampleRate: 48000,
        bufferSize: 256,
        channels: Channels.stereo,
        lowLatency: true,
      );
      final requiredVoices = _schedule.events.length + 32;
      _mixer.setMaxActiveVoiceCount(requiredVoices.clamp(64, 1023));

      final song = switch (level.audioSource) {
        BundledLevelAudioSource(:final assetPath) => _mixer.loadAsset(
          assetPath,
          mode: LoadMode.disk,
        ),
        LocalLevelAudioSource(:final filePath) => _mixer.loadFile(
          filePath,
          mode: LoadMode.disk,
        ),
      };
      final sources = await Future.wait([
        song,
        _mixer.loadAsset('assets/audio/hair_set.wav'),
        _mixer.loadAsset('assets/audio/long_hair_set.wav'),
        _mixer.loadAsset('assets/audio/long_pull.wav'),
        _mixer.loadAsset('assets/audio/long_release.wav'),
        _mixer.loadAsset('assets/audio/section_end.wav'),
        for (var index = 1; index <= 8; index++)
          _mixer.loadAsset('assets/audio/pluck_success_$index.wav'),
        _mixer.loadAsset('assets/audio/pluck_near.wav'),
      ]);
      _song = sources[0];
      _hairSet = sources[1];
      _longHairSet = sources[2];
      _longPull = sources[3];
      _longRelease = sources[4];
      _sectionEnd = sources[5];
      _perfectPlucks = List.unmodifiable(sources.sublist(6, 14));
      _nearPluck = sources[14];

      _subscriptions.add(
        _song.soundEvents.listen((event) {
          if (event.event != SoundEventType.handleIsNoMoreValid ||
              event.handle != _songHandle) {
            return;
          }
          _songHandle = null;
          _pausedPosition = _chart.duration;
          _processing.add(RhythmPlaybackState.completed);
        }),
      );
      for (final source in sources.skip(1)) {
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
      if (_mixer.isInitialized) await _mixer.deinitAsync();
      rethrow;
    }
  }

  @override
  Future<void> startSong({Duration lead = Duration.zero}) =>
      _restartAt(Duration.zero, lead: lead);

  @override
  Future<void> pauseSong() async {
    if (!_prepared) return;
    _runGeneration++;
    _pausedPosition = position;
    await _stopRun(resetPosition: false);
  }

  @override
  Future<void> resumeSong({Duration lead = Duration.zero}) =>
      _restartAt(_pausedPosition, lead: lead);

  @override
  Future<void> stopSong() async {
    _runGeneration++;
    await _stopRun(resetPosition: true);
  }

  Future<void> _restartAt(
    Duration fromPosition, {
    required Duration lead,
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
      _song,
      _clockAnchor.engineTime,
      volume: 1,
    );
    _mixer.seek(handle, fromPosition);
    _songHandle = handle;

    _scheduleCursor = _firstEventAfter(fromPosition);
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
      final source = switch (event.type) {
        RhythmAudioEventType.hairSet => _hairSet,
        RhythmAudioEventType.longHairSet => _longHairSet,
        RhythmAudioEventType.sectionEnd => _sectionEnd,
      };
      final handle = _mixer.playScheduled(
        source,
        _engineTimeForSongPosition(event.position),
        duration: event.duration,
        volume: switch (event.type) {
          RhythmAudioEventType.hairSet => 1.8,
          RhythmAudioEventType.longHairSet => 2.0,
          RhythmAudioEventType.sectionEnd => 3.6,
        },
      );
      _automaticHandles.add(handle);
      _scheduleCursor++;
    }
  }

  int _firstEventAfter(Duration position) {
    var low = 0;
    var high = _schedule.events.length;
    while (low < high) {
      final middle = low + ((high - low) >> 1);
      if (_schedule.events[middle].position <= position) {
        low = middle + 1;
      } else {
        high = middle;
      }
    }
    return low;
  }

  Duration _engineTimeForSongPosition(Duration songPosition) =>
      _clockAnchor.engineTimeAt(songPosition);

  @override
  void startLongPull({required Duration releasePosition}) {
    stopLongPull();
    final pull = _mixer.play(_longPull, volume: 2.6, looping: true);
    final releaseAt = _engineTimeForSongPosition(releasePosition);
    _mixer.stopScheduled(pull, releaseAt);
    _longPullHandle = pull;
    final release = _mixer.playScheduled(
      _longRelease,
      releaseAt,
      duration: _tickDurationAt(releasePosition),
      volume: 1.4,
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
    final voice = pluckToneVoiceFor(
      toneIndex,
      sampleCount: _perfectPlucks.length,
    );
    final source = _perfectPlucks[voice.sampleIndex];
    _playReactive(source, volume: 1);
  }

  @override
  void playNearPluck() => _playReactive(_nearPluck, volume: 2.0);

  void _playReactive(AudioSource source, {required double volume}) {
    final handle = _mixer.play(source, volume: volume);
    _automaticHandles.add(handle);
    _mixer.stopScheduled(handle, _mixer.getEngineTime() + _oneShotDuration);
  }

  Duration _tickDurationAt(Duration songPosition) {
    final beat = _chart.timeline.beatAt(songPosition);
    return _chart.timeline.durationAtBeat(beat + _chart.tickBeats) -
        songPosition;
  }

  Future<void> _stopRun({required bool resetPosition}) async {
    _scheduleTimer?.cancel();
    _scheduleTimer = null;
    final handles = <SoundHandle>{..._automaticHandles, ?_songHandle};
    _songHandle = null;
    _longPullHandle = null;
    _longReleaseHandle = null;
    _automaticHandles.clear();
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
    if (_mixer.isInitialized) await _mixer.deinitAsync();
  }
}
