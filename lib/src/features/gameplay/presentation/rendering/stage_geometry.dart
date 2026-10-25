import 'dart:math' as math;
import 'dart:ui';

import '../../../levels/domain/rhythm_chart.dart';

/// Where one hair grows and which way it points.
final class HairPlacement {
  const HairPlacement({
    required this.anchor,
    required this.direction,
    required this.length,
  });

  final Offset anchor;

  /// Unit vector pointing away from the body.
  final Offset direction;
  final double length;

  Offset get tip => anchor + direction * length;

  HairPlacement withLengthFraction(double fraction) => HairPlacement(
    anchor: anchor,
    direction: direction,
    length: length * fraction,
  );
}

/// Layout of the vegetable body and its beard for one canvas size.
///
/// Everything size-dependent is computed once here; the painter keeps one
/// instance until the canvas is resized. Hair roots never move, so their
/// placements are memoized per cue.
final class StageGeometry {
  StageGeometry(this.size)
    : bodyHeight = _bodyHeightFor(size),
      bodyTop = -size.height * 0.12,
      hairLength = math.min(size.height * 0.22, 72.0),
      longHairPullDistance = math.min(size.height * 0.16, 54.0);

  /// Pixel size of the authored body sprites all source points refer to.
  static const _sourceWidth = 912.0;
  static const _sourceHeight = 976.0;

  /// Authored Y of the beard line, sampled evenly from left to right.
  static const _beardY = <double>[
    463,
    502,
    540,
    573,
    602,
    625,
    643,
    657,
    668,
    658,
    644,
    622,
    598,
    568,
    533,
    493,
    450,
  ];

  final Size size;
  final double bodyHeight;
  final double bodyTop;
  final double hairLength;
  final double longHairPullDistance;

  late final double bodyWidth = bodyHeight * _sourceWidth / _sourceHeight;
  late final double bodyLeft = (size.width - bodyWidth) / 2;
  late final double bodyScale = bodyHeight / _sourceHeight;
  late final Rect bodyRect = Rect.fromLTWH(
    bodyLeft,
    bodyTop,
    bodyWidth,
    bodyHeight,
  );
  final Map<HairCue, HairPlacement> _cuePlacements = Map.identity();

  static double _bodyHeightFor(Size size) =>
      math.min(size.height * 1.15, size.width * 0.58);

  /// Maps a point of the authored body sprite onto the canvas.
  Offset bodySourcePoint(Offset point) =>
      Offset(bodyLeft + point.dx * bodyScale, bodyTop + point.dy * bodyScale);

  HairPlacement placementForCue(HairCue cue, RhythmSection section) =>
      _cuePlacements[cue] ??= placementAt(section.visualProgressForCue(cue));

  /// Placement at [progress] along the beard, 0 on the left and 1 on the
  /// right; values outside that range continue the curve.
  HairPlacement placementAt(double progress) {
    final before = _beardPoint(progress - 0.001);
    final after = _beardPoint(progress + 0.001);
    final tangent = after - before;
    final rawNormal = Offset(-tangent.dy, tangent.dx);
    final direction = rawNormal / rawNormal.distance;
    final anchor = _beardPoint(progress) - direction * 1.5;
    return HairPlacement(
      anchor: anchor,
      direction: direction,
      length: hairLength,
    );
  }

  Offset _beardPoint(double progress) {
    final angle = math.pi * (0.85 - progress * 0.70);
    final sourceX = 456 + 375 * math.cos(angle);
    final scaledIndex = progress * (_beardY.length - 1);
    final lower = scaledIndex.floor().clamp(0, _beardY.length - 2);
    final fraction = scaledIndex - lower;
    final sourceY =
        _beardY[lower] + (_beardY[lower + 1] - _beardY[lower]) * fraction;
    final centerLift = 4.5 * math.sin(math.pi * progress.clamp(0.0, 1.0));
    return Offset(
      bodyLeft + sourceX / _sourceWidth * bodyWidth,
      bodyTop + sourceY / _sourceHeight * bodyHeight - centerLift,
    );
  }
}
