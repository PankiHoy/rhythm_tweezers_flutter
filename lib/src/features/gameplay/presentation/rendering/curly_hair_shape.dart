import 'dart:math' as math;
import 'dart:ui';

import 'garden_sprite_regions.dart';

/// Size of a curly hair's stem and loop for a stage whose short hair is
/// [hairLength] long.
///
/// The look is the original one; its limits were once fixed pixel sizes
/// tuned for a 72 px hair, so they are kept as shares of the hair length and
/// the curly hair scales with the stage like every other sprite.
final class CurlyHairShape {
  const CurlyHairShape._({
    required this.stemWidth,
    required this.loopDiameter,
    required this.loopCenter,
  });

  /// A curly hair against a short one.
  static const lengthFactor = 1.22;

  /// The hair length the original limits were tuned for.
  static const _tunedHairLength = 72.0;
  static const _tunedStemMax = 10.0;
  static const _tunedLoopMax = 35.0;

  static const _stemWidening = 1.55;
  static const _loopPerLength = 0.46;
  static const _loopOffStem = 0.38;
  static const _loopAlongStem = 0.34;

  /// [length] is the stem as drawn now (growing or stretched), and
  /// [loopProgress] how far the loop has curled up.
  factory CurlyHairShape.of({
    required double hairLength,
    required double length,
    required double loopProgress,
  }) {
    const stem = HairAtlasRegions.curlyStem;
    final limit = hairLength / _tunedHairLength;
    final stemWidth = math.min(
      stem.width / stem.height * length * _stemWidening,
      _tunedStemMax * limit,
    );
    final loopDiameter =
        math.min(length * _loopPerLength, _tunedLoopMax * limit) * loopProgress;
    return CurlyHairShape._(
      stemWidth: stemWidth,
      loopDiameter: loopDiameter,
      loopCenter: Offset(loopDiameter * _loopOffStem, length * _loopAlongStem),
    );
  }

  final double stemWidth;
  final double loopDiameter;

  /// In the stem's frame: x across it, y along it from the root.
  final Offset loopCenter;
}
