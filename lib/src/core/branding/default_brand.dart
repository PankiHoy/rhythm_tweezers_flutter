import 'app_brand.dart';

/// Working brand for development builds.
///
/// The product name and rank terms follow the reference game and must be
/// replaced together with the placeholder skin before a public release.
final defaultBrand = AppBrand(
  displayName: 'Rhythm Tweezers',
  logoLines: const ['Rhythm', 'Tweezers'],
  disclaimer: 'Unofficial fan project · not affiliated with Nintendo',
  judgeName: 'Salon Inspector',
  ranks: const RankLabels(
    tryAgain: 'Try Again',
    ok: 'OK',
    superb: 'Superb',
    perfect: 'Perfect!',
  ),
  judge: const JudgeLines(
    flawless: 'Not a single stray hair. Flawless work!',
    shortHairsSteady: 'Your plucking kept a steady beat.',
    shortHairsShaky: 'Your plucks drifted off the beat.',
    curlyHairsStrong: 'You held every curly hair all the way.',
    curlyHairsWeak: 'The curly hairs slipped out of your grip.',
    memoryStrong: 'You plucked from memory without a peek.',
    memoryWeak: 'You lost track when the leaves covered up.',
    finaleStrong: 'You kept your cool right to the end.',
    finaleWeak: 'Your rhythm wobbled toward the end.',
    overallSolid: 'A tidy job, all things considered.',
    overallRough: 'Let\'s take it from the top.',
  ),
  menu: MenuCopy(
    play: 'Play',
    chooseLevel: 'Choose a level',
    back: 'Back',
    retry: 'Try again',
    levels: 'Levels',
    resume: 'Resume',
    paused: 'Paused',
    notPlayed: 'Not played yet',
    best: 'Best',
    newBest: 'New best!',
    levelsUnavailable: 'Could not load levels',
    countInReady: 'READY',
    countInGo: 'GO!',
    cleared: 'Cleared!',
    comingSoon: 'Coming soon',
    moreLevels: 'More levels on the way',
    levelLabel: (number) => 'Level $number',
    perfectToUnlock: (title) => 'Get a Perfect on $title',
    unlocked: (title) => '$title unlocked!',
  ),
);
