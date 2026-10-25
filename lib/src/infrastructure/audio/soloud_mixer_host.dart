import 'package:audio_session/audio_session.dart';
import 'package:flutter_soloud/flutter_soloud.dart';

/// Owns the single native SoLoud mixer for the whole app.
///
/// Menu audio and gameplay share one low-latency mixer. It is initialized once
/// and never torn down between screens, so leaving a level cannot silence the
/// menu, and each adapter only loads and frees its own sources.
final class SoLoudMixerHost {
  SoLoud get mixer => SoLoud.instance;
  Future<void>? _initializing;

  Future<void> ensureInitialized() => _initializing ??= _initialize();

  Future<void> _initialize() async {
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
      if (!mixer.isInitialized) {
        await mixer.init(
          sampleRate: 48000,
          bufferSize: 256,
          channels: Channels.stereo,
          lowLatency: true,
        );
      }
    } catch (_) {
      _initializing = null;
      rethrow;
    }
  }
}
