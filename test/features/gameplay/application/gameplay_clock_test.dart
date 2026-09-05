import 'package:flutter_test/flutter_test.dart';
import 'package:rhythm_tweezers/src/features/gameplay/application/gameplay_clock.dart';

void main() {
  test('visual clock interpolates and gently corrects small drift', () {
    final monotonic = _FakeMonotonicClock();
    final clock = GameplayClock(clock: monotonic)
      ..startFrom(const Duration(seconds: 1));
    monotonic.elapsed = const Duration(milliseconds: 100);

    for (var frame = 0; frame < 7; frame++) {
      expect(clock.needsAudioPosition, isFalse);
      expect(clock.advance(), const Duration(milliseconds: 1100));
    }

    expect(clock.needsAudioPosition, isTrue);
    expect(
      clock.advance(const Duration(milliseconds: 1120)),
      const Duration(microseconds: 1103600),
    );
  });

  test('visual clock snaps to audio after a large discontinuity', () {
    final monotonic = _FakeMonotonicClock();
    final clock = GameplayClock(clock: monotonic)..startFrom(Duration.zero);
    monotonic.elapsed = const Duration(milliseconds: 100);

    for (var frame = 0; frame < 7; frame++) {
      expect(clock.needsAudioPosition, isFalse);
      clock.advance();
    }

    expect(clock.needsAudioPosition, isTrue);
    expect(
      clock.advance(const Duration(milliseconds: 300)),
      const Duration(milliseconds: 300),
    );
  });
}

final class _FakeMonotonicClock implements MonotonicClock {
  @override
  Duration elapsed = Duration.zero;

  @override
  void reset() => elapsed = Duration.zero;

  @override
  void start() {}

  @override
  void stop() {}
}
