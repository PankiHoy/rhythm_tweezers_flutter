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

  /// Holds the song at the current position. With [fadeOut] the music dies
  /// away over that time instead of cutting off; [position] still freezes at
  /// the moment of the call, so a resume picks up from there.
  Future<void> pauseSong({Duration fadeOut = Duration.zero});

  Future<void> resumeSong({
    Duration lead = Duration.zero,
    CountInPlan? countIn,
  });

  /// Ends the song, fading it out over [fadeOut] when given.
  Future<void> stopSong({Duration fadeOut = Duration.zero});
  void startLongPull({required Duration releasePosition});
  void stopLongPull();
  void playPerfectPluck({required int toneIndex});
  void playNearPluck();

  /// Fanfare and cheer when the last vegetable is done.
  void playClearCelebration();
  Future<void> dispose();
}
