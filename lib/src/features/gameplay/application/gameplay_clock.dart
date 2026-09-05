/// Smooth visual clock corrected against the authoritative native audio head.
///
/// Frame time is used only for interpolation. Every eighth frame the estimate
/// is gently corrected, or snapped after a large discontinuity.
final class GameplayClock {
  GameplayClock({MonotonicClock? clock})
    : _clock = clock ?? StopwatchMonotonicClock();

  static const _correctionIntervalFrames = 8;
  static const _snapThreshold = Duration(milliseconds: 24);
  static const _gentleCorrectionFactor = 0.18;

  final MonotonicClock _clock;
  Duration _correction = Duration.zero;
  int _frameCounter = 0;

  Duration get estimatedPosition => _clock.elapsed + _correction;

  /// Lets the caller avoid crossing the native audio boundary on frames where
  /// this visual clock only needs its monotonic interpolation.
  bool get needsAudioPosition =>
      (_frameCounter + 1) % _correctionIntervalFrames == 0;

  void reset() {
    _clock
      ..stop()
      ..reset();
    _correction = Duration.zero;
    _frameCounter = 0;
  }

  void startFrom(Duration audioPosition) {
    _clock
      ..stop()
      ..reset()
      ..start();
    _correction = audioPosition;
    _frameCounter = 0;
  }

  void resumeFrom(Duration audioPosition) {
    _correction = audioPosition - _clock.elapsed;
    _clock.start();
  }

  void stop() => _clock.stop();

  void reanchor(Duration audioPosition) {
    _correction = audioPosition - _clock.elapsed;
  }

  Duration advance([Duration? audioPosition]) {
    var nextPosition = estimatedPosition;
    _frameCounter++;
    if (_frameCounter % _correctionIntervalFrames != 0 ||
        audioPosition == null) {
      return nextPosition;
    }

    final difference = audioPosition - nextPosition;
    if (difference.inMicroseconds.abs() < _snapThreshold.inMicroseconds) {
      _correction += _scaled(difference, _gentleCorrectionFactor);
    } else if (audioPosition > Duration.zero) {
      _correction += difference;
    }
    nextPosition = estimatedPosition;
    return nextPosition;
  }

  static Duration _scaled(Duration value, double factor) =>
      Duration(microseconds: (value.inMicroseconds * factor).round());
}

abstract interface class MonotonicClock {
  Duration get elapsed;
  void start();
  void stop();
  void reset();
}

final class StopwatchMonotonicClock implements MonotonicClock {
  final Stopwatch _stopwatch = Stopwatch();

  @override
  Duration get elapsed => _stopwatch.elapsed;

  @override
  void reset() => _stopwatch.reset();

  @override
  void start() => _stopwatch.start();

  @override
  void stop() => _stopwatch.stop();
}
