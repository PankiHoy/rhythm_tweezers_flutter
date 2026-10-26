import '../../core/skin/game_skin.dart';

/// Development skin built from third-party reference assets.
///
/// The stage art and rhythm samples are not licensed for redistribution; the
/// menu, count-in, and celebration sounds are CC0. Ship a skin with
/// original or licensed assets before any public release, then bind it in the
/// composition root instead of this one.
const placeholderSkin = GameSkin(
  id: 'placeholder-reference',
  stage: StageSpriteSet(
    background: 'assets/riq/Resources/Sprites/background_pink.png',
    vegetableBodies: [
      'assets/riq/Resources/Sprites/head_onion.png',
      'assets/riq/Resources/Sprites/head_turnip.png',
      'assets/riq/Resources/Sprites/head_potato.png',
    ],
    faceSheet: 'assets/riq/Resources/Sprites/head_features_sprites.png',
    hairSheet: 'assets/riq/Resources/Sprites/head_hair_sprites.png',
    rememberSheet: 'assets/riq/Resources/Sprites/remember_sprites.png',
  ),
  sounds: SoundKit(
    hairSet: 'assets/audio/hair_set.wav',
    longHairSet: 'assets/audio/long_hair_set.wav',
    longPull: 'assets/audio/long_pull.wav',
    longRelease: 'assets/audio/long_release.wav',
    sectionEnd: 'assets/audio/section_end.wav',
    perfectPlucks: [
      'assets/audio/pluck_success_1.wav',
      'assets/audio/pluck_success_2.wav',
      'assets/audio/pluck_success_3.wav',
      'assets/audio/pluck_success_4.wav',
      'assets/audio/pluck_success_5.wav',
      'assets/audio/pluck_success_6.wav',
      'assets/audio/pluck_success_7.wav',
      'assets/audio/pluck_success_8.wav',
    ],
    nearPluck: 'assets/audio/pluck_near.wav',
    // CC0 sounds; see assets/sfx/CREDITS.md.
    countInReady: 'assets/sfx/gameplay/ready.flac',
    countInGo: 'assets/sfx/gameplay/go.flac',
    clearedFanfare: 'assets/sfx/gameplay/cleared_fanfare.flac',
    cheer: 'assets/sfx/gameplay/cheer.flac',
  ),
  ui: UiSoundKit(
    tap: 'assets/sfx/ui/tap.flac',
    back: 'assets/sfx/ui/back.flac',
    denied: 'assets/sfx/ui/denied.flac',
    confirm: 'assets/sfx/ui/confirm.flac',
    levelStart: 'assets/sfx/ui/level_start.flac',
    resume: 'assets/sfx/ui/resume.flac',
    exitToLevels: 'assets/sfx/ui/exit_to_levels.flac',
    resultLine: 'assets/sfx/ui/result_line.flac',
    rankTryAgain: 'assets/sfx/ui/rank_try_again.flac',
    rankOk: 'assets/sfx/ui/rank_ok.flac',
    rankSuperb: 'assets/sfx/ui/rank_superb.flac',
    rankPerfect: 'assets/sfx/ui/rank_perfect.flac',
    levelPick: 'assets/sfx/ui/level_pick.flac',
    steps: [
      'assets/sfx/ui/step_1.flac',
      'assets/sfx/ui/step_2.flac',
      'assets/sfx/ui/step_3.flac',
      'assets/sfx/ui/step_4.flac',
      'assets/sfx/ui/step_5.flac',
      'assets/sfx/ui/step_6.flac',
      'assets/sfx/ui/step_7.flac',
      'assets/sfx/ui/step_8.flac',
    ],
    menuMusic: 'assets/sfx/music/menu_loop.flac',
  ),
);
