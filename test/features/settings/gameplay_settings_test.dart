import 'package:flutter_test/flutter_test.dart';
import 'package:rhythm_tweezers/src/features/settings/domain/gameplay_settings.dart';

void main() {
  test('input calibration shifts where a tap is judged', () {
    const late = GameplaySettings(inputOffset: Duration(milliseconds: 60));
    const early = GameplaySettings(inputOffset: Duration(milliseconds: -40));

    expect(
      late.judgementPositionFor(const Duration(seconds: 2)),
      const Duration(milliseconds: 2060),
    );
    expect(
      early.judgementPositionFor(const Duration(seconds: 2)),
      const Duration(milliseconds: 1960),
    );
    expect(
      const GameplaySettings().judgementPositionFor(const Duration(seconds: 2)),
      const Duration(seconds: 2),
    );
  });

  test('a negative calibration never judges before the song starts', () {
    const early = GameplaySettings(inputOffset: Duration(milliseconds: -40));

    expect(
      early.judgementPositionFor(const Duration(milliseconds: 10)),
      Duration.zero,
    );
  });

  test('copyWith keeps what it is not given', () {
    const settings = GameplaySettings(inputOffset: Duration(milliseconds: 15));

    expect(settings.copyWith().inputOffset, settings.inputOffset);
    expect(
      settings.copyWith(inputOffset: Duration.zero).inputOffset,
      Duration.zero,
    );
  });
}
