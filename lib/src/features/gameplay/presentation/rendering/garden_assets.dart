import 'dart:ui' as ui;

import 'package:flutter/services.dart';

/// Owns decoded stage images and releases their native memory with the screen.
final class GardenAssets {
  const GardenAssets({
    required this.background,
    required this.bodies,
    required this.features,
    required this.hair,
    required this.remember,
  });

  final ui.Image background;
  final List<ui.Image> bodies;
  final ui.Image features;
  final ui.Image hair;
  final ui.Image remember;

  static const _paths = [
    'assets/riq/Resources/Sprites/background_pink.png',
    'assets/riq/Resources/Sprites/head_onion.png',
    'assets/riq/Resources/Sprites/head_turnip.png',
    'assets/riq/Resources/Sprites/head_potato.png',
    'assets/riq/Resources/Sprites/head_features_sprites.png',
    'assets/riq/Resources/Sprites/head_hair_sprites.png',
    'assets/riq/Resources/Sprites/remember_sprites.png',
  ];

  static Future<GardenAssets> load() async {
    final decoded = <ui.Image>[];
    try {
      final images = await Future.wait(
        _paths.map((path) async {
          final image = await _loadImage(path);
          decoded.add(image);
          return image;
        }),
      );
      return GardenAssets(
        background: images[0],
        bodies: List.unmodifiable(images.sublist(1, 4)),
        features: images[4],
        hair: images[5],
        remember: images[6],
      );
    } catch (_) {
      for (final image in decoded) {
        image.dispose();
      }
      rethrow;
    }
  }

  static Future<ui.Image> _loadImage(String asset) async {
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

  void dispose() {
    background.dispose();
    for (final body in bodies) {
      body.dispose();
    }
    features.dispose();
    hair.dispose();
    remember.dispose();
  }
}
