import '../../../levels/domain/rhythm_level.dart';
import '../../domain/count_in_plan.dart';

enum RhythmPlaybackState { completed }

/// Platform-independent audio boundary consumed by gameplay orchestration.
abstract interface class RhythmAudioEngine {
  Duration get position;
  Stream<RhythmPlaybackState> get processingStateStream;
  Stream<void> get interruptionStream;

  Future<void> prepare(RhythmLevel level);

  /// Starts the song after [lead]; a [countIn] is scheduled on the same
  /// native timeline, relative to the moment the song starts.
  Future<void> startSong({Duration lead = Duration.zero, CountInPlan? countIn});
  Future<void> pauseSong();
  Future<void> resumeSong({
    Duration lead = Duration.zero,
    CountInPlan? countIn,
  });
  Future<void> stopSong();
  void startLongPull({required Duration releasePosition});
  void stopLongPull();
  void playPerfectPluck({required int toneIndex});
  void playNearPluck();

  /// Fanfare and cheer when the last vegetable is done.
  void playClearCelebration();
  Future<void> dispose();
}
