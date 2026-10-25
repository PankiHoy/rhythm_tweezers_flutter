import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:rhythm_tweezers/src/features/gameplay/presentation/rendering/stage_geometry.dart';

import '../../../../support/chart_fixtures.dart';

void main() {
  const phone = Size(874, 402);

  test('the body is centred and sized from the shorter stage side', () {
    final geometry = StageGeometry(phone);

    // Height-bound on a phone: 402 × 1.15.
    expect(geometry.bodyHeight, closeTo(462.3, 0.001));
    expect(geometry.bodyRect.center.dx, closeTo(phone.width / 2, 0.001));
    expect(geometry.bodyRect.top, closeTo(-48.24, 0.001));
    expect(geometry.bodyScale, closeTo(geometry.bodyHeight / 976, 1e-9));

    // Width-bound on a tall canvas.
    expect(StageGeometry(const Size(400, 900)).bodyHeight, closeTo(232, 0.001));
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
    expect(middle.anchor.dx, closeTo(phone.width / 2, 0.5));
    // The beard is a mirror image around the chin.
    expect(left.direction.dx, closeTo(-right.direction.dx, 0.05));
    expect(middle.anchor.dy, greaterThan(left.anchor.dy));
  });

  test('hair and pull lengths are capped on large canvases', () {
    final large = StageGeometry(const Size(2000, 1200));

    expect(large.hairLength, 72);
    expect(large.longHairPullDistance, 54);
    expect(StageGeometry(phone).longHairPullDistance, closeTo(54, 0.001));
    expect(StageGeometry(const Size(600, 200)).hairLength, closeTo(44, 0.001));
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
