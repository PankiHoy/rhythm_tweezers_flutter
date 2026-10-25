import 'package:flutter_test/flutter_test.dart';
import 'package:rhythm_tweezers/src/features/gameplay/presentation/stage/stage_reactions.dart';

import '../../../../support/chart_fixtures.dart';

void main() {
  // Quarter-beat grid.
  final chart = chartWithSections([
    [0, 1],
    [0],
  ]);
  final first = chart.hairs[0];
  final last = chart.hairs[1];
  late StageReactions reactions;

  setUp(() => reactions = StageReactions(chart));

  test('nothing reacts before the first pluck', () {
    expect(reactions.pincerClosedAt(4), isFalse);
    expect(reactions.onionLift(4), 0);
    expect(reactions.faceReactionProgress(4), 0);
    expect(reactions.smileProgress(4, sectionIndex: 0), 0);
    expect(reactions.pluckCountFor(0), 0);
    expect(reactions.pincerCatchUpProgress(4), 1);
    expect(reactions.pincerCatchUpFromBeat, isNull);
  });

  test('the jaws stay shut for exactly one tick after a pluck', () {
    reactions.recordPluck(first, beat: 4, completesSection: false);

    expect(reactions.pincerClosedAt(4), isTrue);
    expect(reactions.pincerClosedAt(4.24), isTrue);
    expect(reactions.pincerClosedAt(4.25), isFalse);
    expect(reactions.pincerClosedAt(3.9), isFalse);
  });

  test('the body jerks up fast and settles within half a beat', () {
    reactions.recordPluck(first, beat: 4, completesSection: false);

    expect(reactions.onionLift(4), 0);
    final rising = reactions.onionLift(4.025);
    final peak = reactions.onionLift(4.05);
    final settling = reactions.onionLift(4.3);
    expect(rising, inExclusiveRange(0, peak));
    expect(peak, closeTo(16, 0.001));
    expect(settling, inExclusiveRange(0, peak));
    expect(reactions.onionLift(4.5), 0);
  });

  test('the face pulse peaks mid-reaction and returns to rest', () {
    reactions.recordPluck(first, beat: 4, completesSection: false);

    expect(reactions.faceReactionProgress(4.25), closeTo(1, 0.000001));
    expect(reactions.faceReactionProgress(4.1), inExclusiveRange(0, 1));
    expect(reactions.faceReactionProgress(4.5), 0);
  });

  test('only the hair that completes a section starts its smile', () {
    reactions.recordPluck(first, beat: 4, completesSection: false);
    expect(reactions.smileProgress(4.2, sectionIndex: 0), 0);

    reactions.recordPluck(last, beat: 5, completesSection: true);
    expect(reactions.smileProgress(4.9, sectionIndex: 0), 0);
    expect(reactions.smileProgress(5.125, sectionIndex: 0), closeTo(0.5, 1e-9));
    expect(reactions.smileProgress(6, sectionIndex: 0), 1);
    // The next vegetable arrives with a neutral face.
    expect(reactions.smileProgress(6, sectionIndex: 1), 0);
  });

  test('plucks are counted per section', () {
    reactions
      ..recordPluck(first, beat: 4, completesSection: false)
      ..recordPluck(last, beat: 5, completesSection: true)
      ..recordPluck(chart.hairs[2], beat: 12, completesSection: true);

    expect(reactions.pluckCountFor(0), 2);
    expect(reactions.pluckCountFor(1), 1);
  });

  test('the pincer catches up with the clock over one tick', () {
    reactions.startPincerCatchUp(fromBeat: 4, beat: 4.5);

    expect(reactions.pincerCatchUpFromBeat, 4);
    expect(reactions.pincerCatchUpProgress(4.5), 0);
    expect(reactions.pincerCatchUpProgress(4.625), closeTo(0.5, 1e-9));
    expect(reactions.pincerCatchUpProgress(4.75), 1);

    reactions.cancelPincerCatchUp();
    expect(reactions.pincerCatchUpFromBeat, isNull);
    expect(reactions.pincerCatchUpProgress(4.5), 1);
  });

  test('a slow grid never stretches the smile past one beat', () {
    final slow = StageReactions(
      chartWithSections([
        [0],
      ], tickBeats: 2),
    );
    slow.recordPluck(first, beat: 4, completesSection: true);

    expect(slow.smileProgress(4.5, sectionIndex: 0), closeTo(0.5, 1e-9));
    expect(slow.smileProgress(5, sectionIndex: 0), 1);
  });
}
