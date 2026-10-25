// Renders the app icon masters: the brand mascot plus the skin's own
// background, curly hair, and tweezers sprites.
//
// Run: flutter test tool/app_icon/render_app_icon_test.dart
// Then: python3 tool/app_icon/export_app_icons.py
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rhythm_tweezers/src/core/ui/widgets/onion_mascot.dart';
import 'package:rhythm_tweezers/src/features/gameplay/presentation/rendering/garden_sprite_regions.dart';
import 'package:rhythm_tweezers/src/infrastructure/skins/placeholder_skin.dart';

const _master = 1024.0;
const _outDir = 'build/app_icon';

void main() {
  test('render app icon masters', () async {
    final background = await _decode(placeholderSkin.stage.background);
    final hair = await _decode(placeholderSkin.stage.hairSheet);
    Directory(_outDir).createSync(recursive: true);

    await _write('icon_full.png', (canvas) {
      _paintBackground(canvas, background);
      _paintArtwork(canvas, hair);
    });
    await _write(
      'icon_background.png',
      (canvas) => _paintBackground(canvas, background),
    );
    // Adaptive icon foregrounds must keep content inside the central 66/108.
    await _write('icon_foreground.png', (canvas) {
      canvas
        ..translate(_master / 2, _master / 2)
        ..scale(0.64)
        ..translate(-_master / 2, -_master / 2);
      _paintArtwork(canvas, hair);
    });
    background.dispose();
    hair.dispose();
  });
}

Future<ui.Image> _decode(String asset) async {
  final codec = await ui.instantiateImageCodec(File(asset).readAsBytesSync());
  try {
    return (await codec.getNextFrame()).image;
  } finally {
    codec.dispose();
  }
}

Future<void> _write(String name, void Function(Canvas canvas) paint) async {
  final recorder = ui.PictureRecorder();
  paint(Canvas(recorder));
  final image = await recorder.endRecording().toImage(
    _master.toInt(),
    _master.toInt(),
  );
  final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
  File('$_outDir/$name').writeAsBytesSync(bytes!.buffer.asUint8List());
  image.dispose();
}

final _sprite = Paint()..filterQuality = FilterQuality.high;

/// Stage background, centre-cropped to a square.
void _paintBackground(Canvas canvas, ui.Image background) {
  final side = math.min(background.width, background.height).toDouble();
  final source = Rect.fromCenter(
    center: Offset(background.width / 2, background.height / 2),
    width: side,
    height: side,
  );
  canvas.drawImageRect(
    background,
    source,
    const Rect.fromLTWH(0, 0, _master, _master),
    _sprite,
  );
}

void _paintArtwork(Canvas canvas, ui.Image hair) {
  // Ground shadow.
  canvas.drawOval(
    Rect.fromCenter(center: const Offset(500, 880), width: 520, height: 70),
    Paint()..color = const Color(0x33B0306A),
  );

  canvas
    ..save()
    ..translate(512, 560)
    ..rotate(-0.06)
    ..translate(-512, -560)
    ..save()
    ..translate(512 - 330, 170);
  paintOnionMascot(canvas, const Size.square(660), halo: Colors.white);
  canvas.restore();

  // A curly hair grows out of the bulb and the tweezers grip its tip, drawn
  // exactly as the stage renderer orients them: sprite top at the anchor,
  // extending along the pull direction.
  const root = Offset(742, 478);
  const direction = Offset(0.6, -0.8);
  const hairLength = 128.0;
  _curlyHair(
    canvas,
    hair,
    root: root,
    direction: direction,
    length: hairLength,
  );

  const pincerHeight = 175.0;
  final jaws = root + direction * (hairLength - 4);
  _oriented(
    canvas,
    hair,
    HairAtlasRegions.pluckLines,
    jaws + direction * (pincerHeight + 4),
    direction,
    height: 58,
  );
  _oriented(
    canvas,
    hair,
    HairAtlasRegions.closedPincer,
    jaws,
    direction,
    height: pincerHeight,
  );
  canvas.restore();
}

/// Same construction as the stage renderer: a stem sprite plus the fully
/// grown loop at a third of its length, in the hair's own frame.
void _curlyHair(
  Canvas canvas,
  ui.Image atlas, {
  required Offset root,
  required Offset direction,
  required double length,
}) {
  const stemWidth = 22.0;
  final diameter = length * 0.46;
  canvas
    ..save()
    ..translate(root.dx, root.dy)
    ..rotate(math.atan2(direction.dy, direction.dx) - math.pi / 2)
    ..drawImageRect(
      atlas,
      HairAtlasRegions.curlyStem,
      Rect.fromLTWH(-stemWidth / 2, 0, stemWidth, length),
      _sprite,
    )
    ..drawImageRect(
      atlas,
      HairAtlasRegions.largestCurlyLoop,
      Rect.fromCenter(
        center: Offset(diameter * 0.38, length * 0.34),
        width: diameter,
        height: diameter,
      ),
      _sprite,
    )
    ..restore();
}

void _oriented(
  Canvas canvas,
  ui.Image atlas,
  Rect source,
  Offset anchor,
  Offset direction, {
  required double height,
  double? width,
}) {
  final drawnWidth = width ?? source.width / source.height * height;
  canvas
    ..save()
    ..translate(anchor.dx, anchor.dy)
    ..rotate(math.atan2(direction.dy, direction.dx) - math.pi / 2)
    ..drawImageRect(
      atlas,
      source,
      Rect.fromLTWH(-drawnWidth / 2, 0, drawnWidth, height),
      _sprite,
    )
    ..restore();
}
