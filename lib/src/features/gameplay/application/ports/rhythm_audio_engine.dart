import '../../../levels/domain/rhythm_level.dart';

enum RhythmPlaybackState { completed }

/// Platform-independent audio boundary consumed by gameplay orchestration.
abstract interface class RhythmAudioEngine {
  Duration get position;
  Stream<RhythmPlaybackState> get processingStateStream;
  Stream<void> get interruptionStream;

  Future<void> prepare(RhythmLevel level);
  Future<void> startSong({Duration lead = Duration.zero});
  Future<void> pauseSong();
  Future<void> resumeSong({Duration lead = Duration.zero});
  Future<void> stopSong();
  void startLongPull({required Duration releasePosition});
  void stopLongPull();
  void playPerfectPluck({required int toneIndex});
  void playNearPluck();
  Future<void> dispose();
}
