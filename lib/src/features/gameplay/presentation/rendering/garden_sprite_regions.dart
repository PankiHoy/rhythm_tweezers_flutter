import 'dart:ui';

import 'stage_geometry.dart';

/// Source rectangles inside the hair atlas (`StageSpriteSet.hairSheet`).
///
/// A replacement skin has to keep this layout or ship its own table. The
/// app-icon generator reads the same regions.
abstract final class HairAtlasRegions {
  /// Growth frames of a short hair, shortest first.
  static const shortHairFrames = [
    Rect.fromLTWH(38, 1259, 81, 78),
    Rect.fromLTWH(46, 1952, 69, 94),
    Rect.fromLTWH(55, 1719, 49, 122),
    Rect.fromLTWH(69, 1491, 21, 150),
  ];
  static const brokenHair = Rect.fromLTWH(58, 3983, 32, 63);

  /// Full-length authored curly-hair stem.
  static const curlyStem = Rect.fromLTWH(79, 208, 18, 259);
  static const largestCurlyLoop = Rect.fromLTWH(45, 3284, 74, 74);

  /// Growth frames of the curl, smallest first.
  static const curlyLoopFrames = [
    Rect.fromLTWH(73, 3477, 24, 26),
    Rect.fromLTWH(69, 3645, 32, 31),
    Rect.fromLTWH(66, 2609, 41, 43),
    Rect.fromLTWH(59, 2780, 51, 49),
    largestCurlyLoop,
  ];
  static const closedPincer = Rect.fromLTWH(46, 2165, 69, 160);
  static const openPincer = Rect.fromLTWH(25, 2361, 111, 163);
  static const follicle = Rect.fromLTWH(73, 3477, 24, 26);
  static const pluckBurst = Rect.fromLTWH(34, 4827, 82, 44);
  static const pluckRays = Rect.fromLTWH(42, 4976, 62, 32);
  static const pluckLines = Rect.fromLTWH(58, 4335, 47, 62);
}

/// Source rectangles inside the remember-cover atlas.
abstract final class RememberAtlasRegions {
  static const left = Rect.fromLTRB(2, 18, 571, 917);
  static const pair = Rect.fromLTRB(679, 13, 1854, 571);
  static const right = Rect.fromLTRB(1956, 16, 2556, 915);
  static const hand = Rect.fromLTRB(2663, 0, 3125, 600);

  /// X of the hand's stem inside [hand], which is centred under the pair.
  static const handStemCenterX = 163.0;
}

/// Source rectangles inside the face atlas (`StageSpriteSet.faceSheet`).
abstract final class FaceAtlasRegions {
  static const happyLowerFace = Rect.fromLTWH(3, 2, 494, 351);
  static const neutralLowerFace = Rect.fromLTWH(3, 586, 408, 145);
  static const pluckLowerFace = Rect.fromLTWH(4, 372, 460, 127);
  static const noseLeft = Rect.fromLTWH(5, 866, 104, 98);
  static const noseRight = Rect.fromLTWH(165, 866, 103, 98);
  static const pluckChin = Rect.fromLTWH(193, 516, 94, 65);
  static const closedEye = Rect.fromLTWH(325, 735, 160, 106);
  static const mustache = Rect.fromLTWH(274, 864, 209, 89);

  /// Eye sizes, smallest first; the eyes widen with every plucked hair.
  static const eyeFrames = [
    Rect.fromLTWH(191, 1414, 82, 82),
    Rect.fromLTWH(101, 1413, 87, 87),
    Rect.fromLTWH(2, 1414, 94, 93),
    Rect.fromLTWH(356, 1288, 102, 102),
    Rect.fromLTWH(245, 1288, 108, 108),
    Rect.fromLTWH(128, 1288, 114, 114),
    Rect.fromLTWH(3, 1288, 121, 122),
    Rect.fromLTWH(287, 1141, 129, 128),
    Rect.fromLTWH(149, 1141, 134, 133),
    Rect.fromLTWH(2, 1141, 144, 143),
    Rect.fromLTWH(171, 970, 149, 148),
    Rect.fromLTWH(1, 970, 166, 167),
  ];
}

/// How each body sprite sits against the onion, in the skin's body order
/// (onion, turnip, potato), as measured on the reference game: every body
/// keeps its own aspect ratio, and the potato rides higher.
abstract final class BodyAtlasLayouts {
  static const bodies = [
    BodyLayout(),
    BodyLayout(scale: 1.009, top: -1.5),
    BodyLayout(scale: 1.012, top: -36),
  ];

  static BodyLayout forBody(int index) => bodies[index % bodies.length];
}

/// The background sprite: its art without the padding around it, and the
/// horizontal shift (twelve triangles) after which its pattern repeats.
abstract final class BackgroundAtlasLayout {
  static const art = Rect.fromLTRB(2, 2, 1921, 1081);
  static const patternRepeat = 1717.0;
}
