import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:rhythm_tweezers/src/features/gameplay/application/song_end_signal.dart';

void main() {
  testWidgets('waiting completes as soon as the song ends', (tester) async {
    final signal = SongEndSignal();
    var done = false;
    unawaited(
      signal
          .wait(timeout: const Duration(seconds: 10))
          .then((_) => done = true),
    );

    await tester.pump(const Duration(seconds: 3));
    expect(done, isFalse);

    signal.markEnded();
    await tester.pump();
    expect(done, isTrue);
    expect(signal.hasEnded, isTrue);
  });

  testWidgets('a silent outro stops the wait at the timeout', (tester) async {
    final signal = SongEndSignal();
    var done = false;
    unawaited(
      signal.wait(timeout: const Duration(seconds: 2)).then((_) => done = true),
    );

    await tester.pump(const Duration(milliseconds: 1999));
    expect(done, isFalse);
    await tester.pump(const Duration(milliseconds: 1));
    expect(done, isTrue);
    expect(signal.hasEnded, isFalse);
  });

  test('nothing is awaited once the song has ended', () async {
    final signal = SongEndSignal()..markEnded();

    await signal.wait(timeout: const Duration(days: 1));
  });

  test('nothing is awaited when no outro is left', () async {
    await SongEndSignal().wait(timeout: Duration.zero);
    await SongEndSignal().wait(timeout: const Duration(seconds: -1));
  });

  testWidgets('every waiter is released by one end signal', (tester) async {
    final signal = SongEndSignal();
    var completed = 0;
    for (var index = 0; index < 2; index++) {
      unawaited(
        signal
            .wait(timeout: const Duration(seconds: 5))
            .then((_) => completed++),
      );
    }

    signal.markEnded();
    await tester.pump();
    expect(completed, 2);
    // Lets the abandoned timeout timers run out.
    await tester.pump(const Duration(seconds: 5));
  });
}
