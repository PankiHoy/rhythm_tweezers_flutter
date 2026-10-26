import 'dart:math' as math;

import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:rhythm_tweezers/src/features/gameplay/application/gameplay_run.dart';
import 'package:rhythm_tweezers/src/features/gameplay/presentation/rendering/stage_geometry.dart';
import 'package:rhythm_tweezers/src/features/gameplay/presentation/stage/pincer_snap.dart';
import 'package:rhythm_tweezers/src/features/gameplay/presentation/stage/stage_reactions.dart';
import 'package:rhythm_tweezers/src/features/gameplay/presentation/stage/stage_scene.dart';

import '../../../../support/chart_fixtures.dart';

void main() {
  group('PincerSnap', () {
    test('jabs in within a frame, eases back, holds, and returns', () {
      expect(PincerSnap.depthAt(-0.01), 0);
      expect(PincerSnap.depthAt(0), 0);
      expect(PincerSnap.depthAt(0.06), closeTo(1, 1e-3));
      expect(PincerSnap.depthAt(0.14), closeTo(0.72, 1e-9));
      expect(PincerSnap.depthAt(0.25), 0.72);
      expect(PincerSnap.depthAt(0.38), 0.72);
      expect(PincerSnap.depthAt(0.44), inExclusiveRange(0, 0.72));
      expect(PincerSnap.depthAt(PincerSnap.durationBeats), 0);
    });

    test('the jab is sharp; easing back and returning are smooth', () {
      // The reference jabs in within a single frame.
      expect(PincerSnap.depthAt(0.03), greaterThan(0.8));
      var previous = PincerSnap.depthAt(0.06);
      for (var beat = 0.065; beat <= 0.6; beat += 0.005) {
        final depth = PincerSnap.depthAt(beat);
        expect((depth - previous).abs(), lessThan(0.06), reason: 'at $beat');
        expect(depth, inInclusiveRange(0, 1));
        previous = depth;
      }
    });

    test('the jaws stay shut through the jab and the hold', () {
      expect(PincerSnap.closedAt(-0.01), isFalse);
      expect(PincerSnap.closedAt(0), isTrue);
      expect(PincerSnap.closedAt(0.41), isTrue);
      expect(PincerSnap.closedAt(PincerSnap.closedBeats), isFalse);
    });

    test('the jab reaches about a third of a hair', () {
      final geometry = StageGeometry(const Size(1280, 720));
      expect(
        geometry.pincerLungeDistance,
        closeTo(geometry.hairLength * 0.35, 1e-9),
      );
    });
  });

  group('StageReactions', () {
    final chart = chartWithSections([
      [0, 1],
    ]);

    test('a tap closes the jaws and jabs, hair or no hair', () {
      final reactions = StageReactions(chart)..recordSnap(beat: 2);

      expect(reactions.pincerClosedAt(2.1), isTrue);
      expect(reactions.pincerLungeAt(2.06), closeTo(1, 1e-3));
      expect(reactions.pincerClosedAt(2.5), isFalse);
      expect(reactions.pincerLungeAt(2.5), 0);
      expect(reactions.onionLift(2.2), 0, reason: 'only a pluck moves it');
    });

    test('a later tap restarts the snap', () {
      final reactions = StageReactions(chart)
        ..recordSnap(beat: 2)
        ..recordSnap(beat: 2.3);

      expect(reactions.pincerLungeAt(2.36), closeTo(1, 1e-3));
      expect(reactions.pincerClosedAt(2.7), isTrue);
    });

    test('a released curly hair still shuts the jaws for a tick', () {
      final reactions = StageReactions(chart)
        ..recordPluck(chart.hairs.first, beat: 5, completesSection: false);

      expect(reactions.pincerClosedAt(5.1), isTrue);
      expect(reactions.pincerLungeAt(5.1), 0, reason: 'no tap, no jab');
    });
  });

  test('the scene snaps the tweezers on a tap with nothing to pluck', () {
    final chart = chartWithSections([
      [0, 1],
    ]);
    final scene = StageScene()
      ..begin(GameplayRun(chart, random: math.Random(1)))
      ..moveToBeat(1.5);

    expect(scene.pincerClosed, isFalse);
    expect(scene.pincerLunge, 0);

    scene.pincerSnapped();
    scene.moveToBeat(1.56);
    expect(scene.pincerClosed, isTrue);
    expect(scene.pincerLunge, closeTo(1, 1e-3));
    expect(scene.pluckEffectEvent, isNull);

    scene.moveToBeat(2.1);
    expect(scene.pincerClosed, isFalse);
    expect(scene.pincerLunge, 0);
  });

  test('a new run starts with open, resting tweezers', () {
    final chart = chartWithSections([
      [0],
    ]);
    final scene = StageScene()
      ..begin(GameplayRun(chart, random: math.Random(1)))
      ..moveToBeat(1)
      ..pincerSnapped()
      ..begin(GameplayRun(chart, random: math.Random(1)))
      ..moveToBeat(1.06);

    expect(scene.pincerClosed, isFalse);
    expect(scene.pincerLunge, 0);
  });
}
