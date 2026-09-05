part of 'garden_painter.dart';

class _StageGeometry {
  const _StageGeometry(this.size);

  static const _onionBeardY = <double>[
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

  double get bodyHeight => math.min(size.height * 1.15, size.width * 0.58);
  double get bodyWidth => bodyHeight * 912 / 976;
  double get bodyTop => -size.height * 0.12;
  double get bodyLeft => (size.width - bodyWidth) / 2;
  double get bodyScale => bodyHeight / 976;
  Rect get bodyRect => Rect.fromLTWH(bodyLeft, bodyTop, bodyWidth, bodyHeight);
  double get longHairPullDistance => math.min(size.height * 0.16, 54.0);

  Offset bodySourcePoint(Offset point) =>
      Offset(bodyLeft + point.dx * bodyScale, bodyTop + point.dy * bodyScale);

  _HairPlacement placementForCue(HairCue cue, RhythmSection section) =>
      placementAt(section.visualProgressForCue(cue));

  _HairPlacement placementAt(double progress) {
    final before = _beardPoint(progress - 0.001);
    final after = _beardPoint(progress + 0.001);
    final tangent = after - before;
    final rawNormal = Offset(-tangent.dy, tangent.dx);
    final direction = rawNormal / rawNormal.distance;
    final anchor = _beardPoint(progress) - direction * 1.5;
    final length = math.min(size.height * 0.22, 72.0);
    return _HairPlacement(anchor: anchor, direction: direction, length: length);
  }

  Offset _beardPoint(double progress) {
    final angle = math.pi * (0.85 - progress * 0.70);
    final sourceX = 456 + 375 * math.cos(angle);
    final scaledIndex = progress * (_onionBeardY.length - 1);
    final lower = scaledIndex.floor().clamp(0, _onionBeardY.length - 2);
    final fraction = scaledIndex - lower;
    final sourceY =
        _onionBeardY[lower] +
        (_onionBeardY[lower + 1] - _onionBeardY[lower]) * fraction;
    final centerLift = 2.5 * math.sin(math.pi * progress.clamp(0.0, 1.0));
    return Offset(
      bodyLeft + sourceX / 912 * bodyWidth,
      bodyTop + sourceY / 976 * bodyHeight - centerLift,
    );
  }
}

class _HairPlacement {
  const _HairPlacement({
    required this.anchor,
    required this.direction,
    required this.length,
  });

  final Offset anchor;
  final Offset direction;
  final double length;

  Offset get tip => anchor + direction * length;
}
