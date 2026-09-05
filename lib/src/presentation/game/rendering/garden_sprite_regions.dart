part of 'garden_painter.dart';

const _faceSourceOffset = Offset(0, -120);

const _shortHairFrames = [
  Rect.fromLTWH(38, 1259, 81, 78),
  Rect.fromLTWH(46, 1952, 69, 94),
  Rect.fromLTWH(55, 1719, 49, 122),
  Rect.fromLTWH(69, 1491, 21, 150),
];

// Full-length authored curly-hair stem. The short arc near y=3983 is an
// effect fragment, not the base hair sprite.
const _curlyStem = Rect.fromLTWH(79, 208, 18, 259);
const _curlyLoopFrames = [
  Rect.fromLTWH(73, 3477, 24, 26),
  Rect.fromLTWH(69, 3645, 32, 31),
  Rect.fromLTWH(66, 2609, 41, 43),
  Rect.fromLTWH(59, 2780, 51, 49),
  Rect.fromLTWH(45, 3284, 74, 74),
];
const _closedPincer = Rect.fromLTWH(46, 2165, 69, 160);
const _openPincer = Rect.fromLTWH(25, 2361, 111, 163);
const _follicle = Rect.fromLTWH(73, 3477, 24, 26);
const _pluckBurst = Rect.fromLTWH(34, 4827, 82, 44);
const _pluckRays = Rect.fromLTWH(42, 4976, 62, 32);
const _pluckLines = Rect.fromLTWH(58, 4335, 47, 62);

const _rememberLeft = Rect.fromLTRB(2, 18, 571, 917);
const _rememberPair = Rect.fromLTRB(679, 13, 1854, 571);
const _rememberRight = Rect.fromLTRB(1956, 16, 2556, 915);
const _rememberHand = Rect.fromLTRB(2663, 0, 3125, 600);
const _rememberHandStemCenterX = 163.0;
const _rememberVerticalOffset = -50.0;

const _happyLowerFace = Rect.fromLTWH(3, 2, 494, 351);
const _neutralLowerFace = Rect.fromLTWH(3, 586, 408, 145);
const _pluckLowerFace = Rect.fromLTWH(4, 372, 460, 127);
const _noseLeft = Rect.fromLTWH(5, 866, 104, 98);
const _noseRight = Rect.fromLTWH(165, 866, 103, 98);
const _pluckChin = Rect.fromLTWH(193, 516, 94, 65);
const _closedEye = Rect.fromLTWH(325, 735, 160, 106);
const _mustache = Rect.fromLTWH(274, 864, 209, 89);
const _eyeFrames = [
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
