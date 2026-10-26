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
/// Proportions follow the reference game (Rhythm Tweezers 3), measured on its
/// 16:9 frames: the onion is 0.90 of the screen height with its top at the
/// screen edge, hairs, tweezers, and leaves are drawn at the body's sprite
/// scale, and the beard is an ellipse arc. On screens wider than 16:9 the
/// stage keeps its height-based size and shows more background at the sides.
///
/// Everything size-dependent is computed once here; the painter keeps one
/// instance until the canvas is resized. Hair roots never move, so their
/// placements are memoized per cue.
final class StageGeometry {
  StageGeometry(this.size) : bodyHeight = _bodyHeightFor(size) {
    bodyTop = bodyHeight * _bodyTopFraction;
  }

  /// Pixel size of the onion sprite that all body source points refer to.
  static const _sourceWidth = 912.0;
  static const _sourceHeight = 976.0;

  /// The onion's height against the screen's, and against its width for
  /// screens narrower than 16:9.
  static const _bodyHeightPerScreenHeight = 0.9001;
  static const _bodyHeightPerScreenWidth = _bodyHeightPerScreenHeight * 9 / 16;

  /// The onion's top sits just above the screen edge.
  static const _bodyTopFraction = -0.0047;

  /// Beard ellipse in body source pixels: hairs grow from its lower arc,
  /// from progress 0 on the left to 1 on the right, pointing away from its
  /// centre.
  static const _beardCenter = Offset(453, 230);
  static const _beardRadiusX = 474.0;
  static const _beardRadiusY = 412.0;
  static const _beardSweep = 1.786;

  /// Roots sit this far inside the beard line, in body source pixels, so a
  /// hair never shows a gap at its base.
  static const _rootTuck = 2.25;

  /// A full-grown short hair, in body source pixels: the atlas frame at the
  /// body's own scale.
  static const _hairSourceLength = 150.0;

  /// The tweezers' length in body source pixels.
  static const _pincerSourceHeight = 165.0;

  /// How far a curly hair is pulled before it lets go, against hair length.
  static const _pullPerHairLength = 0.75;

  /// How deep the tweezers jab in on a tap, against hair length.
  static const _lungePerHairLength = 0.35;

  /// The leaves are drawn slightly larger than the body's sprite scale.
  static const _coverPerBodyScale = 1.063;

  final Size size;
  final double bodyHeight;
  late final double bodyTop;

  late final double bodyWidth = bodyHeight * _sourceWidth / _sourceHeight;
  late final double bodyLeft = (size.width - bodyWidth) / 2;
  late final double bodyScale = bodyHeight / _sourceHeight;
  late final Rect bodyRect = Rect.fromLTWH(
    bodyLeft,
    bodyTop,
    bodyWidth,
    bodyHeight,
  );
  late final double hairLength = _hairSourceLength * bodyScale;
  late final double longHairPullDistance = hairLength * _pullPerHairLength;
  late final double pincerLungeDistance = hairLength * _lungePerHairLength;
  late final double pincerHeight = _pincerSourceHeight * bodyScale;

  /// Scale of the Remember cover sprites.
  late final double coverScale = bodyScale * _coverPerBodyScale;
  final Map<HairCue, HairPlacement> _cuePlacements = Map.identity();

  static double _bodyHeightFor(Size size) => math.min(
    size.height * _bodyHeightPerScreenHeight,
    size.width * _bodyHeightPerScreenWidth,
  );

  /// Maps a point of the onion sprite onto the canvas.
  Offset bodySourcePoint(Offset point) =>
      Offset(bodyLeft + point.dx * bodyScale, bodyTop + point.dy * bodyScale);

  /// Where a body sprite of [imageSize] is drawn: at its own aspect ratio,
  /// centred on the onion, scaled and lifted by its [layout].
  Rect bodyRectFor(Size imageSize, BodyLayout layout) {
    final scale = bodyScale * layout.scale;
    final width = imageSize.width * scale;
    return Rect.fromLTWH(
      bodyRect.center.dx - width / 2,
      bodyTop + layout.top * bodyScale,
      width,
      imageSize.height * scale,
    );
  }

  HairPlacement placementForCue(HairCue cue, RhythmSection section) =>
      _cuePlacements[cue] ??= placementAt(section.visualProgressForCue(cue));

  /// Placement at [progress] along the beard, 0 on the left and 1 on the
  /// right; values outside that range continue the curve.
  HairPlacement placementAt(double progress) {
    final angle = math.pi / 2 + _beardSweep * (0.5 - progress);
    final source = Offset(
      _beardCenter.dx + _beardRadiusX * math.cos(angle),
      _beardCenter.dy + _beardRadiusY * math.sin(angle),
    );
    final radial = source - _beardCenter;
    final direction = radial / radial.distance;
    return HairPlacement(
      anchor: bodySourcePoint(source) - direction * (_rootTuck * bodyScale),
      direction: direction,
      length: hairLength,
    );
  }
}

/// How one body sprite sits against the onion that the face and beard are
/// laid out on: [scale] against the onion's sprite scale, and [top] in onion
/// source pixels.
final class BodyLayout {
  const BodyLayout({this.scale = 1, this.top = 0});

  final double scale;
  final double top;
}
