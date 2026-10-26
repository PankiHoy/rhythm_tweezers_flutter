import 'dart:math' as math;
import 'dart:ui';

import '../../../levels/domain/rhythm_chart.dart';
import 'stage_geometry.dart';

/// Where the tweezers are and which way their handle points.
final class PincerPose {
  const PincerPose({required this.jaw, required this.direction});

  /// The closing tips.
  final Offset jaw;

  /// Unit vector from the tips towards the handle.
  final Offset direction;
}

/// The tweezers' flight onto the stage before a vegetable's response, as in
/// the reference game: they drop in from above the top-left edge along a
/// parabola, swinging left and then in to the first hair, turning from a
/// flat carry to the beard's angle on the way.
///
/// Measured on the reference at 1280×720 and kept in body source pixels, so
/// it scales with the stage. The flight ends exactly where the response
/// starts, so the tweezers carry straight on along the beard.
abstract final class PincerEntrance {
  /// Length of the flight for a four-beat pattern.
  static const beats = 2.0;

  /// Start, above the screen, and the parabola's control point.
  static const _start = Offset(34.3, -117.4);
  static const _control = Offset(-325.4, 276.8);

  /// The handle's angle while carried in, before the turn begins.
  static const _carryAngle = 196 * math.pi / 180;

  /// Share of the flight before the tweezers start turning to the beard.
  static const _turnStart = 0.3;

  /// Beats the flight lasts before [section]'s response: half a short
  /// pattern at most, so it never starts before the vegetable arrives.
  static double beatsFor(RhythmSection section) =>
      math.min(beats, section.patternLength / 2);

  static double startBeatFor(RhythmSection section) =>
      section.responseStartBeat - beatsFor(section);

  /// The pose at [beat], or null outside the flight.
  static PincerPose? poseAt(
    StageGeometry geometry,
    RhythmSection section,
    double beat,
  ) {
    final duration = beatsFor(section);
    final progress = (beat - startBeatFor(section)) / duration;
    if (progress < 0 || progress >= 1) return null;

    final arrival = geometry.placementAt(0);
    final start = geometry.bodySourcePoint(_start);
    final control = geometry.bodySourcePoint(_control);
    final rest = 1 - progress;
    final jaw =
        start * (rest * rest) +
        control * (2 * progress * rest) +
        arrival.tip * (progress * progress);

    final arrivalAngle = math.atan2(arrival.direction.dy, arrival.direction.dx);
    final turn = ((progress - _turnStart) / (1 - _turnStart)).clamp(0.0, 1.0);
    final angle = _carryAngle + _shortestTurn(_carryAngle, arrivalAngle) * turn;
    return PincerPose(
      jaw: jaw,
      direction: Offset(math.cos(angle), math.sin(angle)),
    );
  }

  static double _shortestTurn(double from, double to) {
    var delta = (to - from) % (2 * math.pi);
    if (delta > math.pi) delta -= 2 * math.pi;
    return delta;
  }
}
