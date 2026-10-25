import 'dart:ui' as ui;

import 'package:flutter/services.dart';

import '../../../../core/skin/game_skin.dart';

/// Skin art decoded once at startup and shared by menus and the stage: the
/// background, vegetable bodies, and face features. It lives as long as the
/// app, so screens borrow it and never dispose it.
final class StageArt {
  const StageArt._({
    required this.background,
    required this.bodies,
    required this.features,
  });

  final ui.Image background;
  final List<ui.Image> bodies;
  final ui.Image features;

  static Future<StageArt> load(StageSpriteSet sprites) async {
    final images = await _decodeAll([
      sprites.background,
      ...sprites.vegetableBodies,
      sprites.faceSheet,
    ]);
    return StageArt._(
      background: images.first,
      bodies: List.unmodifiable(images.sublist(1, images.length - 1)),
      features: images.last,
    );
  }
}

/// Everything the stage paints. Shared [StageArt] is borrowed; only the
/// gameplay-only atlases are owned and released with the screen.
final class GardenAssets {
  const GardenAssets._({
    required this.art,
    required this.hair,
    required this.remember,
    required this._ownsArt,
  });

  final StageArt art;
  final ui.Image hair;
  final ui.Image remember;
  final bool _ownsArt;

  ui.Image get background => art.background;
  List<ui.Image> get bodies => art.bodies;
  ui.Image get features => art.features;

  /// Reuses [shared] art when the app has already decoded it.
  static Future<GardenAssets> load(
    StageSpriteSet sprites, {
    StageArt? shared,
  }) async {
    if (shared != null) {
      final atlases = await _decodeAll([
        sprites.hairSheet,
        sprites.rememberSheet,
      ]);
      return GardenAssets._(
        art: shared,
        hair: atlases[0],
        remember: atlases[1],
        ownsArt: false,
      );
    }
    // Nothing shared: decode everything in one parallel wave.
    final bodyCount = sprites.vegetableBodies.length;
    final images = await _decodeAll(sprites.all);
    return GardenAssets._(
      art: StageArt._(
        background: images[0],
        bodies: List.unmodifiable(images.sublist(1, 1 + bodyCount)),
        features: images[1 + bodyCount],
      ),
      hair: images[2 + bodyCount],
      remember: images[3 + bodyCount],
      ownsArt: true,
    );
  }

  void dispose() {
    hair.dispose();
    remember.dispose();
    if (_ownsArt) _disposeArt(art);
  }

  static void _disposeArt(StageArt art) {
    art.background.dispose();
    for (final body in art.bodies) {
      body.dispose();
    }
    art.features.dispose();
  }
}

/// Decodes all [paths] or none: a failure releases what was already decoded.
Future<List<ui.Image>> _decodeAll(List<String> paths) async {
  final decoded = <ui.Image>[];
  try {
    return await Future.wait(
      paths.map((path) async {
        final image = await _decode(path);
        decoded.add(image);
        return image;
      }),
    );
  } catch (_) {
    for (final image in decoded) {
      image.dispose();
    }
    rethrow;
  }
}

Future<ui.Image> _decode(String asset) async {
  final data = await rootBundle.load(asset);
  final codec = await ui.instantiateImageCodec(
    data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes),
  );
  try {
    return (await codec.getNextFrame()).image;
  } finally {
    codec.dispose();
  }
}
