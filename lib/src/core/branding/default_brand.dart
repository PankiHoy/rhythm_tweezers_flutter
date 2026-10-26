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
    shortHairsSteady: 'Every pluck landed right on the beat.',
    shortHairsShaky: 'Some plucks wandered off the beat.',
    curlyHairsStrong: 'You held every curly hair to the very end.',
    curlyHairsWeak: 'Those curly hairs slipped out of your grip.',
    memoryStrong: 'Not even the Mystery Leaves could fool you.',
    memoryWeak: 'The Mystery Leaves threw you off.',
    finaleStrong: 'Cool and steady right to the last hair.',
    finaleWeak: 'Your rhythm wobbled near the end.',
    overallSolid: 'A tidy trim, all things considered.',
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
    normal: 'Normal',
    hard: 'Hard',
    normalSummary: 'Every hair in plain sight',
    hardSummary: 'Stricter timing and Mystery Leaves',
    hardLocked: 'Get a Perfect on Normal',
    hardUnlocked: 'Hard mode unlocked!',
    howToPlay: 'How to play',
  ),
  onboarding: OnboardingCopy(
    skip: 'Skip',
    next: 'Next',
    letsGo: 'Let\'s go!',
    welcomeTitle: 'Welcome to the salon!',
    welcomeBody:
        'Our veggie regulars are a hairy bunch. Pluck every stray hair in '
        'time with the music!',
    shortTitle: 'Short hairs',
    shortBody:
        'Hairs sprout to the beat. When the tweezers come by, tap in the '
        'same rhythm.',
    curlyTitle: 'Curly hairs',
    curlyBody:
        'A curly hair needs a firm grip: press on its beat and hold until it '
        'pops out.',
    normalTitle: 'Normal',
    normalBody:
        'Every hair in plain sight. Get a Perfect on a level to open its '
        'Hard mode.',
    hardTitle: 'Hard',
    hardBody: 'The timing gets stricter, and Mystery Leaves start to drop in.',
    rememberTitle: 'Mystery Leaves',
    rememberBody:
        'A hand slips a leaf over the beard. The hairs are still there, so '
        'pluck them from memory!',
    readyTitle: 'Shop\'s open!',
    readyBody: 'Your first customer is already in the chair.',
  ),
);
