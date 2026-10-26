/// Asset references for one interchangeable audiovisual skin.
///
/// Gameplay rules never read asset paths directly: the composition root picks
/// a skin, and rendering/audio adapters load exactly what it names. Replacing
/// third-party art or sound means shipping a new skin, not editing features.
final class GameSkin {
  const GameSkin({
    required this.id,
    required this.stage,
    required this.sounds,
    required this.ui,
  });

  final String id;
  final StageSpriteSet stage;
  final SoundKit sounds;
  final UiSoundKit ui;
}

/// Sprite atlases consumed by the gameplay stage renderer.
///
/// The atlases must keep the region layout described in
/// `garden_sprite_regions.dart`; a skin with a different layout also needs
/// its own region tables.
final class StageSpriteSet {
  const StageSpriteSet({
    required this.background,
    required this.vegetableBodies,
    required this.faceSheet,
    required this.hairSheet,
    required this.rememberSheet,
  });

  final String background;
  final List<String> vegetableBodies;
  final String faceSheet;
  final String hairSheet;
  final String rememberSheet;

  List<String> get all => [
    background,
    ...vegetableBodies,
    faceSheet,
    hairSheet,
    rememberSheet,
  ];
}

/// One-shot and loop samples used by the native audio engine.
final class SoundKit {
  const SoundKit({
    required this.hairSet,
    required this.longHairSet,
    required this.longPull,
    required this.longRelease,
    required this.sectionEnd,
    required this.perfectPlucks,
    required this.nearPluck,
    required this.countInReady,
    required this.countInGo,
    required this.clearedFanfare,
    required this.cheer,
  });

  final String hairSet;
  final String longHairSet;
  final String longPull;
  final String longRelease;
  final String sectionEnd;

  /// Tone ladder for consecutive perfect plucks; must not be empty.
  final List<String> perfectPlucks;
  final String nearPluck;
  final String countInReady;
  final String countInGo;
  final String clearedFanfare;
  final String cheer;
}

/// Menu, results, and background-music samples.
final class UiSoundKit {
  const UiSoundKit({
    required this.tap,
    required this.back,
    required this.denied,
    required this.confirm,
    required this.levelStart,
    required this.resume,
    required this.exitToLevels,
    required this.resultLine,
    required this.rankTryAgain,
    required this.rankOk,
    required this.rankSuperb,
    required this.rankPerfect,
    required this.levelPick,
    required this.steps,
    required this.menuMusic,
  });

  final String tap;
  final String back;
  final String denied;
  final String confirm;
  final String levelStart;
  final String resume;
  final String exitToLevels;
  final String resultLine;
  final String rankTryAgain;
  final String rankOk;
  final String rankSuperb;
  final String rankPerfect;
  final String levelPick;

  /// The rungs of [UiAudio.playStep], lowest first.
  final List<String> steps;

  /// Seamless loop played on the menu and level-selection screens.
  final String menuMusic;

  List<String> get all => [
    tap,
    back,
    denied,
    confirm,
    levelStart,
    resume,
    exitToLevels,
    resultLine,
    rankTryAgain,
    rankOk,
    rankSuperb,
    rankPerfect,
    levelPick,
    ...steps,
    menuMusic,
  ];
}
