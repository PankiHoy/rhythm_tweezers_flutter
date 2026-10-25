import 'package:flutter/material.dart';

import '../../../../core/ui/widgets/onion_mascot.dart';
import '../rendering/garden_assets.dart';
import '../rendering/vegetable_portrait_painter.dart';
import 'stage_art_scope.dart';

/// A skin vegetable with its face, for menus. Painted once into its own
/// layer; parents animate it with transforms only.
final class VegetablePortrait extends StatelessWidget {
  const VegetablePortrait({
    super.key,
    required this.size,
    this.vegetable = 0,
    this.expression = PortraitExpression.calm,
  });

  final Size size;

  /// Zero-based vegetable in the sequence; wraps with colour variants.
  final int vegetable;
  final PortraitExpression expression;

  @override
  Widget build(BuildContext context) {
    final art = StageArtScope.maybeOf(context);
    return SizedBox.fromSize(
      size: size,
      child: RepaintBoundary(
        child: art == null
            ? _fallback()
            : ValueListenableBuilder<StageArt?>(
                valueListenable: art,
                builder: (context, loaded, _) => loaded == null
                    ? _fallback()
                    : CustomPaint(
                        painter: VegetablePortraitPainter(
                          art: loaded,
                          vegetable: vegetable,
                          expression: expression,
                        ),
                      ),
              ),
      ),
    );
  }

  Widget _fallback() => Center(child: OnionMascot(size: size.shortestSide));
}
