import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/widgets.dart';
import 'package:flutter_soloud/flutter_soloud.dart';

import '../../core/audio/ui_audio.dart';
import '../../core/diagnostics/app_logger.dart';
import '../../core/skin/game_skin.dart';
import 'soloud_mixer_host.dart';

/// Menu sounds and the menu loop on the shared native mixer.
///
/// Sources are decoded once during the splash. Music fades rather than cuts,
/// and it pauses with the app so it never plays from the background.
final class SoLoudUiAudio implements UiAudio {
  SoLoudUiAudio({
    required this._host,
    required this._sounds,
    required this._logger,
  }) {
    _lifecycle = AppLifecycleListener(
      onHide: _pauseForBackground,
      onShow: _resumeFromBackground,
    );
  }

  static const _musicVolume = 0.45;
  static const _fade = Duration(milliseconds: 450);

  final SoLoudMixerHost _host;
  final UiSoundKit _sounds;
  final AppLogger _logger;
  late final AppLifecycleListener _lifecycle;
  final Map<UiSound, AudioSource> _effects = {};
  final List<AudioSource?> _steps = [];
  AudioSource? _music;
  SoundHandle? _musicHandle;
  Future<void>? _loading;
  var _musicWanted = false;
  var _inBackground = false;

  SoLoud get _mixer => _host.mixer;

  @override
  Future<void> preload() => _loading ??= _load();

  Future<void> _load() async {
    try {
      await _host.ensureInitialized();
      // One unreadable file silences only its own role.
      for (final sound in UiSound.values) {
        final source = await _tryLoad(_pathFor(sound));
        if (source != null) _effects[sound] = source;
      }
      for (final path in _sounds.steps) {
        _steps.add(await _tryLoad(path));
      }
      _music = await _tryLoad(_sounds.menuMusic, mode: LoadMode.disk);
      if (_musicWanted) _startMusic();
    } catch (error, stackTrace) {
      // Sound is decoration: the app keeps working silently.
      _logger.error(
        'Could not load menu audio.',
        error: error,
        stackTrace: stackTrace,
      );
    }
  }

  /// Exhaustive on purpose: a new [UiSound] cannot ship without a sample.
  String _pathFor(UiSound sound) => switch (sound) {
    UiSound.tap => _sounds.tap,
    UiSound.back => _sounds.back,
    UiSound.denied => _sounds.denied,
    UiSound.confirm => _sounds.confirm,
    UiSound.levelStart => _sounds.levelStart,
    UiSound.resume => _sounds.resume,
    UiSound.exitToLevels => _sounds.exitToLevels,
    UiSound.resultLine => _sounds.resultLine,
    UiSound.rankTryAgain => _sounds.rankTryAgain,
    UiSound.rankOk => _sounds.rankOk,
    UiSound.rankSuperb => _sounds.rankSuperb,
    UiSound.rankPerfect => _sounds.rankPerfect,
    UiSound.levelPick => _sounds.levelPick,
  };

  Future<AudioSource?> _tryLoad(
    String path, {
    LoadMode mode = LoadMode.memory,
  }) async {
    try {
      return await _mixer.loadAsset(path, mode: mode);
    } catch (error, stackTrace) {
      _logger.error(
        'Could not load menu sound $path.',
        error: error,
        stackTrace: stackTrace,
      );
      return null;
    }
  }

  @override
  void play(UiSound sound) {
    final source = _effects[sound];
    if (source == null || !_mixer.isInitialized) return;
    final varied = _variedSounds.contains(sound);
    final handle = _mixer.play(
      source,
      volume:
          _volumeFor(sound) * (varied ? 0.92 + _random.nextDouble() * 0.1 : 1),
    );
    // Repeated taps get a slight pitch spread (±25 cents, still in tune
    // with the music) so they never sound robotic.
    if (varied) {
      _mixer.setRelativePlaySpeed(handle, 0.985 + _random.nextDouble() * 0.03);
    }
  }

  @override
  void playStep(int step) {
    if (_steps.isEmpty || !_mixer.isInitialized) return;
    // Each rung is its own tuned recording, so it plays as is.
    final source = _steps[step.clamp(0, _steps.length - 1)];
    if (source != null) _mixer.play(source, volume: _stepVolume);
  }

  static const _stepVolume = 0.9;

  // Tuned phrases (confirm, back) stay in key with the music, so only the
  // short clicks vary.
  static const _variedSounds = {UiSound.tap, UiSound.resultLine};
  final math.Random _random = math.Random();

  static double _volumeFor(UiSound sound) => switch (sound) {
    UiSound.tap || UiSound.back || UiSound.resultLine => 0.8,
    UiSound.denied => 0.7,
    _ => 1.0,
  };

  @override
  void resumeMenuMusic() {
    _musicWanted = true;
    if (!_inBackground) _startMusic();
  }

  @override
  void suspendMenuMusic() {
    _musicWanted = false;
    _fadeOutMusic();
  }

  void _startMusic() {
    final music = _music;
    if (music == null || !_mixer.isInitialized) return;
    final current = _musicHandle;
    if (current != null && _mixer.getIsValidVoiceHandle(current)) {
      _mixer.setPause(current, false);
      return;
    }
    final started = _mixer.play(music, volume: 0, looping: true);
    _mixer.fadeVolume(started, _musicVolume, _fade);
    _musicHandle = started;
  }

  /// The outgoing voice fades and stops on its own, so a quick return to the
  /// menu cross-fades into a fresh loop instead of racing a pending stop.
  /// A stopped loop also costs no decoding while a level plays.
  void _fadeOutMusic() {
    final handle = _musicHandle;
    _musicHandle = null;
    if (handle == null ||
        !_mixer.isInitialized ||
        !_mixer.getIsValidVoiceHandle(handle)) {
      return;
    }
    _mixer
      ..fadeVolume(handle, 0, _fade)
      ..scheduleStop(handle, _fade);
  }

  void _pauseForBackground() {
    _inBackground = true;
    final handle = _musicHandle;
    if (handle != null &&
        _mixer.isInitialized &&
        _mixer.getIsValidVoiceHandle(handle)) {
      _mixer.setPause(handle, true);
    }
  }

  void _resumeFromBackground() {
    _inBackground = false;
    if (_musicWanted) _startMusic();
  }

  void dispose() {
    _lifecycle.dispose();
  }
}
