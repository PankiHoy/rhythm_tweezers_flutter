import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rhythm_tweezers/src/core/branding/app_brand.dart';
import 'package:rhythm_tweezers/src/core/branding/default_brand.dart';
import 'package:rhythm_tweezers/src/core/ui/theme/rhythm_theme.dart';
import 'package:rhythm_tweezers/src/features/levels/domain/game_mode.dart';
import 'package:rhythm_tweezers/src/features/levels/presentation/mode_badges.dart';
import 'package:rhythm_tweezers/src/features/levels/presentation/mode_presentation.dart';

Widget _harness(Widget child) => MaterialApp(
  theme: buildRhythmTheme(),
  home: BrandScope(
    brand: defaultBrand,
    child: Center(child: child),
  ),
);

Color _fillOf(WidgetTester tester) {
  final container = tester.widget<Container>(find.byType(Container));
  return (container.decoration! as ShapeDecoration).color!;
}

void main() {
  const palette = RhythmPalette.standard;

  testWidgets('a badge wears its mode tint and icon by default', (
    tester,
  ) async {
    await tester.pumpWidget(
      _harness(const ModeBadge(mode: GameMode.hard, diameter: 44)),
    );

    expect(_fillOf(tester), GameMode.hard.tint(palette));
    expect(find.byIcon(GameMode.hard.icon), findsOneWidget);
    expect(tester.getSize(find.byType(Container)), const Size(44, 44));
  });

  testWidgets('a badge can take a rank colour instead', (tester) async {
    await tester.pumpWidget(
      _harness(
        ModeBadge(
          mode: GameMode.hard,
          diameter: 44,
          fill: palette.rankPerfect,
          iconColor: palette.surface,
        ),
      ),
    );

    expect(_fillOf(tester), palette.rankPerfect);
    expect(tester.widget<Icon>(find.byType(Icon)).color, palette.surface);
  });

  testWidgets('a tag names the mode', (tester) async {
    await tester.pumpWidget(_harness(const ModeTag(mode: GameMode.hard)));

    expect(find.text(defaultBrand.menu.hard), findsOneWidget);
    expect(find.byIcon(GameMode.hard.icon), findsOneWidget);
  });
}
