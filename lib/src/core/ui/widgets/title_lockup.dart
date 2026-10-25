import 'package:flutter/material.dart';

import '../../branding/app_brand.dart';
import '../theme/rhythm_theme.dart';
import 'outlined_text.dart';

/// Product logo drawn from brand copy: stacked chunky lines with a halo.
final class TitleLockup extends StatelessWidget {
  const TitleLockup({super.key, this.size = 64});

  final double size;

  @override
  Widget build(BuildContext context) {
    final brand = AppBrand.of(context);
    final palette = RhythmPalette.of(context);
    return Semantics(
      header: true,
      label: brand.displayName,
      excludeSemantics: true,
      child: Transform.rotate(
        angle: -0.05,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            for (var index = 0; index < brand.logoLines.length; index++)
              Padding(
                padding: EdgeInsets.only(left: index * size * 0.45),
                child: OutlinedText(
                  brand.logoLines[index],
                  style: RhythmType.display(size),
                  fill: palette.titleFill,
                  stroke: palette.titleStroke,
                  strokeWidth: size * 0.14,
                  halo: palette.titleHalo,
                  haloWidth: size * 0.07,
                ),
              ),
          ],
        ),
      ),
    );
  }
}
