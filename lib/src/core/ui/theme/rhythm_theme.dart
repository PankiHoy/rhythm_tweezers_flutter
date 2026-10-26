import 'package:flutter/material.dart';

/// Colour tokens for menus, overlays, and result screens.
///
/// Gameplay art comes from the skin; everything drawn by Flutter widgets uses
/// these tokens so the whole shell can be re-themed from one place.
@immutable
final class RhythmPalette extends ThemeExtension<RhythmPalette> {
  const RhythmPalette({
    required this.ink,
    required this.inkSoft,
    required this.surface,
    required this.accent,
    required this.onAccent,
    required this.titleFill,
    required this.titleStroke,
    required this.titleHalo,
    required this.scrim,
    required this.results,
    required this.onResults,
    required this.rankTryAgain,
    required this.rankOk,
    required this.rankSuperb,
    required this.rankPerfect,
    required this.levelTints,
    required this.locked,
    required this.skyTop,
    required this.skyBottom,
    required this.cloud,
    required this.hill,
    required this.hillShade,
    required this.soil,
    required this.soilShade,
    required this.stripeLight,
    required this.stripeDark,
    required this.ribbon,
    required this.ribbonShade,
    required this.modeNormal,
    required this.modeHard,
  });

  static const standard = RhythmPalette(
    ink: Color(0xFF3A2233),
    inkSoft: Color(0xFF75606E),
    surface: Color(0xFFFFFFFF),
    accent: Color(0xFFFF8424),
    onAccent: Color(0xFFFFFFFF),
    titleFill: Color(0xFFFF8A24),
    titleStroke: Color(0xFF6A2C0B),
    titleHalo: Color(0xFFFFFFFF),
    scrim: Color(0xB3171218),
    results: Color(0xFF000000),
    onResults: Color(0xFFFFFFFF),
    rankTryAgain: Color(0xFF4F8BFF),
    rankOk: Color(0xFF36B865),
    rankSuperb: Color(0xFFFF3D6E),
    rankPerfect: Color(0xFFFFC21A),
    levelTints: [Color(0xFFFFD8B5), Color(0xFFC6F0D6), Color(0xFFCFE2FF)],
    locked: Color(0xFFDAD4DE),
    skyTop: Color(0xFF7ACBFF),
    skyBottom: Color(0xFFDDF4FF),
    cloud: Color(0xFFFFFFFF),
    hill: Color(0xFF86D86A),
    hillShade: Color(0xFF5AB44A),
    soil: Color(0xFFA86A3D),
    soilShade: Color(0xFF7A4726),
    stripeLight: Color(0xFFFFE886),
    stripeDark: Color(0xFFFFD956),
    ribbon: Color(0xFFFF5C8A),
    ribbonShade: Color(0xFFC73B66),
    modeNormal: Color(0xFFC6F0D6),
    modeHard: Color(0xFFFFC2D1),
  );

  final Color ink;
  final Color inkSoft;
  final Color surface;
  final Color accent;
  final Color onAccent;
  final Color titleFill;
  final Color titleStroke;
  final Color titleHalo;
  final Color scrim;
  final Color results;
  final Color onResults;
  final Color rankTryAgain;
  final Color rankOk;
  final Color rankSuperb;
  final Color rankPerfect;
  final List<Color> levelTints;
  final Color locked;

  // Title-card scenery (main menu).
  final Color skyTop;
  final Color skyBottom;
  final Color cloud;
  final Color hill;
  final Color hillShade;
  final Color soil;
  final Color soilShade;

  // Game-select backdrop and banner.
  final Color stripeLight;
  final Color stripeDark;
  final Color ribbon;
  final Color ribbonShade;

  // Mode picker cards and badges.
  final Color modeNormal;
  final Color modeHard;

  Color levelTint(int number) => levelTints[(number - 1) % levelTints.length];

  static RhythmPalette of(BuildContext context) =>
      Theme.of(context).extension<RhythmPalette>() ?? standard;

  @override
  RhythmPalette copyWith() => this;

  @override
  RhythmPalette lerp(RhythmPalette? other, double t) =>
      t < 0.5 || other == null ? this : other;
}

/// Rounded display typography backed by the bundled variable font.
abstract final class RhythmType {
  static const family = 'Fredoka';

  static TextStyle display(double size, {Color? color, double weight = 700}) =>
      _style(size, weight, color, height: 1);

  static TextStyle body(double size, {Color? color, double weight = 500}) =>
      _style(size, weight, color, height: 1.25);

  static TextStyle _style(
    double size,
    double weight,
    Color? color, {
    required double height,
  }) => TextStyle(
    fontFamily: family,
    fontSize: size,
    height: height,
    color: color,
    fontVariations: [FontVariation('wght', weight)],
  );
}

ThemeData buildRhythmTheme() {
  const palette = RhythmPalette.standard;
  final base = ThemeData(
    brightness: Brightness.light,
    colorScheme: ColorScheme.fromSeed(
      seedColor: palette.accent,
      primary: palette.accent,
      surface: palette.surface,
    ),
    fontFamily: RhythmType.family,
    useMaterial3: true,
    splashFactory: NoSplash.splashFactory,
    extensions: const [palette],
  );
  return base.copyWith(
    textTheme: base.textTheme.apply(
      bodyColor: palette.ink,
      displayColor: palette.ink,
    ),
  );
}
