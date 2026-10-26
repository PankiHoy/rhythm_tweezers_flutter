import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:rhythm_tweezers/src/features/gameplay/presentation/rendering/curly_hair_shape.dart';
import 'package:rhythm_tweezers/src/features/gameplay/presentation/rendering/garden_sprite_regions.dart';
import 'package:rhythm_tweezers/src/features/gameplay/presentation/rendering/remember_cover_renderer.dart';
import 'package:rhythm_tweezers/src/features/gameplay/presentation/rendering/stage_background_painter.dart';
import 'package:rhythm_tweezers/src/features/gameplay/presentation/rendering/stage_geometry.dart';

void main() {
  group('CurlyHairShape', () {
    test('keeps the original look at the size it was tuned for', () {
      const stem = HairAtlasRegions.curlyStem;
      for (final (length, loop) in [(87.84, 1.0), (40.0, 0.5), (10.0, 1.0)]) {
        final shape = CurlyHairShape.of(
          hairLength: 72,
          length: length,
          loopProgress: loop,
        );
        final stemWidth = math.min(
          stem.width / stem.height * length * 1.55,
          10.0,
        );
        final diameter = math.min(length * 0.46, 35.0) * loop;
        expect(shape.stemWidth, closeTo(stemWidth, 1e-9));
        expect(shape.loopDiameter, closeTo(diameter, 1e-9));
        expect(shape.loopCenter, Offset(diameter * 0.38, length * 0.34));
      }
    });

    test('scales with the hair instead of capping at fixed pixels', () {
      final small = CurlyHairShape.of(
        hairLength: 50,
        length: 50 * CurlyHairShape.lengthFactor,
        loopProgress: 1,
      );
      final large = CurlyHairShape.of(
        hairLength: 150,
        length: 150 * CurlyHairShape.lengthFactor,
        loopProgress: 1,
      );

      expect(large.stemWidth, closeTo(small.stemWidth * 3, 1e-9));
      expect(large.loopDiameter, closeTo(small.loopDiameter * 3, 1e-9));
      expect(large.loopCenter.dy, closeTo(small.loopCenter.dy * 3, 1e-9));
    });

    test('the loop curls up from nothing', () {
      expect(
        CurlyHairShape.of(
          hairLength: 72,
          length: 80,
          loopProgress: 0,
        ).loopDiameter,
        0,
      );
    });
  });

  group('StageBackgroundPainter', () {
    test('fills the screen height at the art aspect ratio, centred', () {
      const size = Size(1280, 720);
      final tiles = StageBackgroundPainter.tilesFor(size);

      expect(tiles, hasLength(1), reason: '16:9 needs no side copies');
      final art = tiles.single;
      expect(art.height, 720);
      expect(
        art.width / art.height,
        closeTo(
          BackgroundAtlasLayout.art.width / BackgroundAtlasLayout.art.height,
          1e-9,
        ),
      );
      expect(art.center.dx, closeTo(640, 1e-9));
    });

    test('wide screens continue the pattern edge to edge', () {
      for (final size in [const Size(874, 402), const Size(2400, 600)]) {
        final tiles = StageBackgroundPainter.tilesFor(size);
        final centre = tiles.last;
        expect(centre.center.dx, closeTo(size.width / 2, 1e-9));

        final left = tiles.map((tile) => tile.left).reduce(math.min);
        final right = tiles.map((tile) => tile.right).reduce(math.max);
        expect(left, lessThanOrEqualTo(0));
        expect(right, greaterThanOrEqualTo(size.width));

        // Every copy sits a whole number of pattern repeats from the centre.
        final repeat =
            BackgroundAtlasLayout.patternRepeat *
            size.height /
            BackgroundAtlasLayout.art.height;
        for (final tile in tiles) {
          final steps = (tile.left - centre.left) / repeat;
          expect(steps, closeTo(steps.roundToDouble(), 1e-9));
        }
      }
    });

    test('the padding around the art is never drawn', () {
      const art = BackgroundAtlasLayout.art;
      expect(art.left, greaterThan(0));
      expect(art.top, greaterThan(0));
      expect(art.width, 1919);
      expect(art.height, 1079);
    });
  });

  group('RememberCoverLayout', () {
    // Sprite boxes derived from the reference game at 1280×720.
    final layout = RememberCoverLayout(StageGeometry(const Size(1280, 720)));

    test('the held pair rests over the beard as in the reference', () {
      expect(layout.pair.left, closeTo(225, 3));
      expect(layout.pair.top, closeTo(138, 3));
      expect(layout.pair.center.dx, closeTo(640, 0.001));
      expect(layout.hand.top, closeTo(520, 3));
      expect(layout.hand.left, closeTo(521, 6));
      expect(layout.hand.top, lessThan(layout.pair.bottom));
    });

    test('a single leaf rests on its half, mirrored for the other', () {
      final right = layout.leaf(left: false);
      final left = layout.leaf(left: true);

      expect(right.left, closeTo(624.6, 3));
      expect(right.top, closeTo(180.6, 3));
      expect(left.top, right.top);
      expect(left.right, closeTo(1280 - right.left, 0.001));
    });

    test('the leaves are slightly larger than the body scale', () {
      final geometry = StageGeometry(const Size(1280, 720));
      expect(
        layout.pair.width,
        closeTo(
          RememberAtlasRegions.pair.width * geometry.bodyScale * 1.063,
          1e-6,
        ),
      );
    });
  });

  test('every body sprite keeps its aspect ratio on the stage', () {
    final geometry = StageGeometry(const Size(874, 402));
    for (final (index, size) in const [
      (0, Size(912, 976)),
      (1, Size(976, 992)),
      (2, Size(944, 704)),
    ].indexed.map((entry) => entry.$2)) {
      final rect = geometry.bodyRectFor(size, BodyAtlasLayouts.forBody(index));
      expect(rect.width / rect.height, closeTo(size.width / size.height, 1e-9));
      expect(rect.center.dx, closeTo(437, 1e-9));
    }
  });
}
