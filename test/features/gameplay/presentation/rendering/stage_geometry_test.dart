import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:rhythm_tweezers/src/features/gameplay/presentation/rendering/stage_geometry.dart';

import '../../../../support/chart_fixtures.dart';

void main() {
  const phone = Size(874, 402);

  test('the onion matches the reference game on its 16:9 screen', () {
    // Measured on 1280×720 frames of the reference game.
    final geometry = StageGeometry(const Size(1280, 720));

    expect(geometry.bodyScale, closeTo(0.664, 0.001));
    expect(geometry.bodyRect.top, closeTo(-3, 0.5));
    expect(geometry.bodyRect.center.dx, closeTo(640, 0.001));
    expect(geometry.hairLength, closeTo(99.6, 0.5));
    expect(geometry.pincerHeight, closeTo(109.6, 0.5));
    expect(geometry.coverScale, closeTo(0.706, 0.002));
  });

  test('wider screens keep the height-bound size; narrower ones fit width', () {
    final geometry = StageGeometry(phone);

    expect(geometry.bodyHeight, closeTo(402 * 0.9001, 0.001));
    expect(geometry.bodyRect.center.dx, closeTo(phone.width / 2, 0.001));
    expect(geometry.bodyScale, closeTo(geometry.bodyHeight / 976, 1e-9));
    expect(geometry.hairLength, closeTo(150 * geometry.bodyScale, 1e-9));
    expect(
      StageGeometry(const Size(400, 900)).bodyHeight,
      closeTo(400 * 0.9001 * 9 / 16, 0.001),
    );
  });

  test('hair roots follow the reference beard', () {
    // Roots measured on the reference at 1280×720 for pattern beats 0, 1,
    // 1.5, 1.75, 2, 2.5, and 3 of a four-beat pattern.
    final geometry = StageGeometry(const Size(1280, 720));
    final roots = <double, Offset>{
      0: const Offset(397, 319),
      1 / 3: const Offset(548, 412),
      0.5: const Offset(639, 424),
      7 / 12: const Offset(684, 421),
      2 / 3: const Offset(730, 412),
      5 / 6: const Offset(820, 375),
      1: const Offset(886, 320),
    };
    for (final MapEntry(key: progress, value: root) in roots.entries) {
      expect(
        (geometry.placementAt(progress).anchor - root).distance,
        // Within a percent of the screen height.
        lessThan(7.2),
        reason: 'progress $progress',
      );
    }
  });

  test('bodies keep their own proportions', () {
    final geometry = StageGeometry(const Size(1280, 720));
    const potato = Size(944, 704);
    final rect = geometry.bodyRectFor(
      potato,
      const BodyLayout(scale: 1.012, top: -36),
    );

    expect(rect.width / rect.height, closeTo(944 / 704, 1e-9));
    expect(rect.center.dx, closeTo(640, 0.001));
    expect(rect.top, closeTo(-27, 1));
  });

  test('source points map onto the laid-out body', () {
    final geometry = StageGeometry(phone);

    expect(geometry.bodySourcePoint(Offset.zero), geometry.bodyRect.topLeft);
    final corner = geometry.bodySourcePoint(const Offset(912, 976));
    expect(corner.dx, closeTo(geometry.bodyRect.right, 0.001));
    expect(corner.dy, closeTo(geometry.bodyRect.bottom, 0.001));
  });

  test('hairs point away from the body along the beard', () {
    final geometry = StageGeometry(phone);
    final left = geometry.placementAt(0);
    final middle = geometry.placementAt(0.5);
    final right = geometry.placementAt(1);

    for (final placement in [left, middle, right]) {
      expect(placement.direction.distance, closeTo(1, 1e-9));
      expect(placement.direction.dy, greaterThan(0), reason: 'hairs hang down');
      expect(placement.length, geometry.hairLength);
      expect(
        (placement.tip - placement.anchor).distance,
        closeTo(placement.length, 1e-9),
      );
    }
    expect(left.anchor.dx, lessThan(middle.anchor.dx));
    expect(middle.anchor.dx, lessThan(right.anchor.dx));
    // The beard centres on the onion's silhouette, a few source pixels left
    // of its sprite's centre.
    expect(middle.anchor.dx, closeTo(phone.width / 2, 2));
    // The beard is a mirror image around the chin.
    expect(left.direction.dx, closeTo(-right.direction.dx, 0.05));
    expect(middle.anchor.dy, greaterThan(left.anchor.dy));
  });

  test('the curly pull scales with the hair', () {
    final geometry = StageGeometry(phone);

    expect(
      geometry.longHairPullDistance,
      closeTo(geometry.hairLength * 0.75, 1e-9),
    );
  });

  test('a hair root is computed once per cue', () {
    final chart = chartWithSections([
      [0, 3],
    ]);
    final section = chart.sections.single;
    final geometry = StageGeometry(phone);

    final first = geometry.placementForCue(chart.hairs.first, section);
    expect(geometry.placementForCue(chart.hairs.first, section), same(first));
    expect(first.anchor, geometry.placementAt(0).anchor);
    expect(
      geometry.placementForCue(chart.hairs.last, section).anchor,
      geometry.placementAt(1).anchor,
    );
  });

  test('a shortened placement keeps its root and direction', () {
    final placement = StageGeometry(phone).placementAt(0.3);
    final half = placement.withLengthFraction(0.5);

    expect(half.anchor, placement.anchor);
    expect(half.direction, placement.direction);
    expect(half.length, placement.length / 2);
  });
}
