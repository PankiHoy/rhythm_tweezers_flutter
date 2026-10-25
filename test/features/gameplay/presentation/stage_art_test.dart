import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rhythm_tweezers/src/features/gameplay/presentation/rendering/garden_assets.dart';
import 'package:rhythm_tweezers/src/features/gameplay/presentation/widgets/stage_art_scope.dart';
import 'package:rhythm_tweezers/src/features/gameplay/presentation/widgets/vegetable_portrait.dart';
import 'package:rhythm_tweezers/src/infrastructure/skins/placeholder_skin.dart';

void main() {
  testWidgets('the stage borrows shared art and never releases it', (
    tester,
  ) async {
    await tester.runAsync(() async {
      final art = await StageArt.load(placeholderSkin.stage);
      final assets = await GardenAssets.load(
        placeholderSkin.stage,
        shared: art,
      );

      expect(assets.background, same(art.background));
      assets.dispose();
      expect(assets.hair.debugDisposed, isTrue);
      expect(art.background.debugDisposed, isFalse);
      expect(art.features.debugDisposed, isFalse);
    });
  });

  testWidgets('portraits paint from shared art and fall back without it', (
    tester,
  ) async {
    final art = ValueNotifier<StageArt?>(null);
    await tester.pumpWidget(
      MaterialApp(
        home: StageArtScope(
          art: art,
          child: const Center(
            child: VegetablePortrait(size: Size.square(200), vegetable: 4),
          ),
        ),
      ),
    );
    expect(tester.takeException(), isNull);

    await tester.runAsync(() async {
      art.value = await StageArt.load(placeholderSkin.stage);
    });
    await tester.pump();
    expect(tester.takeException(), isNull);
  });
}
