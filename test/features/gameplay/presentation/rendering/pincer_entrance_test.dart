import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:rhythm_tweezers/src/features/gameplay/presentation/rendering/pincer_entrance.dart';
import 'package:rhythm_tweezers/src/features/gameplay/presentation/rendering/stage_geometry.dart';
import 'package:rhythm_tweezers/src/features/levels/domain/rhythm_chart.dart';

import '../../../../support/chart_fixtures.dart';

/// One four-beat-pattern section: its response starts at beat 4.
RhythmSection _section({double patternLength = 4}) => RhythmSection(
  index: 0,
  startBeat: 0,
  patternLength: patternLength,
  hairs: [hairCue(id: 0, growBeat: 0, patternLength: patternLength)],
);

/// In degrees, 0–360.
double _angleOf(Offset direction) =>
    (math.atan2(direction.dy, direction.dx) * 180 / math.pi) % 360;

void main() {
  const reference = Size(1280, 720);

  test('the flight takes the two beats before the response', () {
    final section = _section();
    final geometry = StageGeometry(reference);

    expect(PincerEntrance.startBeatFor(section), 2);
    expect(PincerEntrance.poseAt(geometry, section, 1.99), isNull);
    expect(PincerEntrance.poseAt(geometry, section, 2), isNotNull);
    expect(PincerEntrance.poseAt(geometry, section, 3.99), isNotNull);
    expect(
      PincerEntrance.poseAt(geometry, section, 4),
      isNull,
      reason: 'the beard travel takes over at the response',
    );
  });

  test('a short pattern gets half of it for the flight', () {
    expect(PincerEntrance.beatsFor(_section(patternLength: 2)), 1);
    expect(PincerEntrance.beatsFor(_section(patternLength: 8)), 2);
  });

  test('the tweezers start above the screen', () {
    final geometry = StageGeometry(reference);
    final start = PincerEntrance.poseAt(geometry, _section(), 2)!;

    // The tips are the lowest point while the handle points up and away.
    expect(start.jaw.dy, lessThan(-geometry.pincerHeight * 0.3));
    expect(start.direction.dy, lessThan(0));
    expect(start.jaw.dx, lessThan(reference.width / 2));
  });

  test('the flight follows the reference path and turn', () {
    // Tips and handle angles measured on the reference at 1280×720, by
    // share of the flight.
    final geometry = StageGeometry(reference);
    final section = _section();
    const samples = [
      (0.226, Offset(274, 39), 195.0),
      (0.472, Offset(232, 149), 183.0),
      (0.636, Offset(231.5, 221), 172.0),
      (0.841, Offset(258, 316), 156.0),
      (0.964, Offset(291, 372.5), 145.0),
    ];
    for (final (share, jaw, angle) in samples) {
      final pose = PincerEntrance.poseAt(geometry, section, 2 + 2 * share)!;
      expect((pose.jaw - jaw).distance, lessThan(16), reason: 'tips at $share');
      expect(
        _angleOf(pose.direction),
        closeTo(angle, 5),
        reason: 'turn at $share',
      );
    }
  });

  test('the path is a parabola that swings left of both ends', () {
    final geometry = StageGeometry(reference);
    final section = _section();
    final xs = [
      for (var beat = 2.0; beat < 4; beat += 0.05)
        PincerEntrance.poseAt(geometry, section, beat)!.jaw.dx,
    ];
    final lowest = xs.reduce(math.min);
    expect(lowest, lessThan(xs.first - 100));
    expect(lowest, lessThan(xs.last - 50));
    // Downward the whole way.
    final ys = [
      for (var beat = 2.0; beat < 4; beat += 0.05)
        PincerEntrance.poseAt(geometry, section, beat)!.jaw.dy,
    ];
    for (var i = 1; i < ys.length; i++) {
      expect(ys[i], greaterThan(ys[i - 1]));
    }
  });

  test('the flight hands over to the beard without a jump', () {
    final geometry = StageGeometry(reference);
    final section = _section();
    final last = PincerEntrance.poseAt(geometry, section, 4 - 1e-6)!;
    final arrival = geometry.placementAt(0);

    expect((last.jaw - arrival.tip).distance, lessThan(0.01));
    expect((last.direction - arrival.direction).distance, lessThan(1e-3));
  });

  test('the flight scales with the stage', () {
    final small = StageGeometry(const Size(640, 360));
    final large = StageGeometry(reference);
    final section = _section();
    for (final beat in [2.0, 2.7, 3.4]) {
      final a = PincerEntrance.poseAt(small, section, beat)!;
      final b = PincerEntrance.poseAt(large, section, beat)!;
      expect((a.jaw * 2 - b.jaw).distance, lessThan(1e-6));
      expect((a.direction - b.direction).distance, lessThan(1e-9));
    }
  });
}
