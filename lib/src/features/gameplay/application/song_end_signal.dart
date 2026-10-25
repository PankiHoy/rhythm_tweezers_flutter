import 'dart:async';

/// Tells the outro when the song has finished playing.
///
/// One signal belongs to one run; a restart takes a fresh one.
final class SongEndSignal {
  bool _ended = false;
  Completer<void>? _waiter;

  bool get hasEnded => _ended;

  void markEnded() {
    _ended = true;
    _waiter?.complete();
    _waiter = null;
  }

  /// Completes when the song ends, or after [timeout] if the audio never
  /// reports completion.
  Future<void> wait({required Duration timeout}) async {
    if (_ended || timeout <= Duration.zero) return;
    final waiter = _waiter ??= Completer<void>();
    await waiter.future.timeout(timeout, onTimeout: () {});
  }
}
