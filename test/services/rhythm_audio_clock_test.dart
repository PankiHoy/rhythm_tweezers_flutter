import 'package:flutter_test/flutter_test.dart';
import 'package:rhythm_tweezers/src/infrastructure/audio/rhythm_audio_clock.dart';

void main() {
  group('RhythmAudioClockAnchor', () {
    test('does not advance the song during scheduling lead', () {
      const anchor = RhythmAudioClockAnchor(
        engineTime: Duration(milliseconds: 500),
        songPosition: Duration.zero,
      );

      expect(
        anchor.songPositionAt(const Duration(milliseconds: 200)),
        Duration.zero,
      );
      expect(
        anchor.songPositionAt(const Duration(milliseconds: 500)),
        Duration.zero,
      );
      expect(
        anchor.songPositionAt(const Duration(milliseconds: 650)),
        const Duration(milliseconds: 150),
      );
    });

    test('preserves the song position when playback resumes', () {
      const anchor = RhythmAudioClockAnchor(
        engineTime: Duration(seconds: 20),
        songPosition: Duration(seconds: 7),
      );

      expect(
        anchor.songPositionAt(const Duration(milliseconds: 20500)),
        const Duration(milliseconds: 7500),
      );
      expect(
        anchor.engineTimeAt(const Duration(milliseconds: 7500)),
        const Duration(milliseconds: 20500),
      );
    });
  });
}
