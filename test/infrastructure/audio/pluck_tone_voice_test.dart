import 'package:flutter_test/flutter_test.dart';
import 'package:rhythm_tweezers/src/infrastructure/audio/pluck_tone_voice.dart';

void main() {
  test('a run longer than eight samples keeps the eighth tone', () {
    expect(pluckToneVoiceFor(0).sampleIndex, 0);
    expect(pluckToneVoiceFor(0).playSpeed, 1);
    expect(pluckToneVoiceFor(7).sampleIndex, 7);
    expect(pluckToneVoiceFor(7).playSpeed, 1);
    expect(pluckToneVoiceFor(8).sampleIndex, 7);
    expect(pluckToneVoiceFor(8).playSpeed, 1);
    expect(pluckToneVoiceFor(9).sampleIndex, 7);
    expect(pluckToneVoiceFor(16).sampleIndex, 7);
    expect(pluckToneVoiceFor(40).playSpeed, 1);
  });
}
