import 'package:flutter/widgets.dart';

/// Every player-facing name and line of copy that identifies the product.
///
/// Features read copy from here instead of hardcoding it, so renaming the
/// game or replacing franchise-flavored wording is a one-file change in the
/// composition root.
final class AppBrand {
  const AppBrand({
    required this.displayName,
    required this.logoLines,
    required this.disclaimer,
    required this.judgeName,
    required this.ranks,
    required this.judge,
    required this.menu,
    required this.onboarding,
  });

  final String displayName;

  /// Logo text split into the lines drawn by the title lockup.
  final List<String> logoLines;
  final String disclaimer;
  final String judgeName;
  final RankLabels ranks;
  final JudgeLines judge;
  final MenuCopy menu;
  final OnboardingCopy onboarding;

  static AppBrand of(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<BrandScope>();
    assert(scope != null, 'No BrandScope found in the widget tree.');
    return scope!.brand;
  }
}

final class RankLabels {
  const RankLabels({
    required this.tryAgain,
    required this.ok,
    required this.superb,
    required this.perfect,
  });

  final String tryAgain;
  final String ok;
  final String superb;
  final String perfect;
}

/// One sentence per judge remark.
final class JudgeLines {
  const JudgeLines({
    required this.flawless,
    required this.shortHairsSteady,
    required this.shortHairsShaky,
    required this.curlyHairsStrong,
    required this.curlyHairsWeak,
    required this.memoryStrong,
    required this.memoryWeak,
    required this.finaleStrong,
    required this.finaleWeak,
    required this.overallSolid,
    required this.overallRough,
  });

  final String flawless;
  final String shortHairsSteady;
  final String shortHairsShaky;
  final String curlyHairsStrong;
  final String curlyHairsWeak;
  final String memoryStrong;
  final String memoryWeak;
  final String finaleStrong;
  final String finaleWeak;
  final String overallSolid;
  final String overallRough;
}

final class MenuCopy {
  const MenuCopy({
    required this.play,
    required this.chooseLevel,
    required this.back,
    required this.retry,
    required this.levels,
    required this.resume,
    required this.paused,
    required this.notPlayed,
    required this.best,
    required this.newBest,
    required this.levelsUnavailable,
    required this.countInReady,
    required this.countInGo,
    required this.cleared,
    required this.comingSoon,
    required this.moreLevels,
    required this.levelLabel,
    required this.perfectToUnlock,
    required this.unlocked,
    required this.normal,
    required this.hard,
    required this.normalSummary,
    required this.hardSummary,
    required this.hardLocked,
    required this.hardUnlocked,
    required this.howToPlay,
  });

  final String play;
  final String chooseLevel;
  final String back;
  final String retry;
  final String levels;
  final String resume;
  final String paused;
  final String notPlayed;
  final String best;
  final String newBest;
  final String levelsUnavailable;

  /// Words of the beat-locked count-in before a run.
  final String countInReady;
  final String countInGo;

  /// Headline of the end-of-level celebration.
  final String cleared;

  /// Teaser tile after the last level.
  final String comingSoon;
  final String moreLevels;

  /// Short label for a level number, e.g. `Level 2`.
  final String Function(int number) levelLabel;

  /// Lock hint naming the level that must be perfected first.
  final String Function(String levelTitle) perfectToUnlock;

  /// Banner shown when a result opens another level.
  final String Function(String levelTitle) unlocked;

  /// Mode names and their one-line summaries in the mode picker.
  final String normal;
  final String hard;
  final String normalSummary;
  final String hardSummary;

  /// Lock hint on Hard until Normal is perfected.
  final String hardLocked;

  /// Banner shown when a result opens Hard for the level.
  final String hardUnlocked;

  /// Menu entry that replays the onboarding.
  final String howToPlay;
}

/// The first-launch explainer cards.
final class OnboardingCopy {
  const OnboardingCopy({
    required this.skip,
    required this.next,
    required this.letsGo,
    required this.welcomeTitle,
    required this.welcomeBody,
    required this.shortTitle,
    required this.shortBody,
    required this.curlyTitle,
    required this.curlyBody,
    required this.normalTitle,
    required this.normalBody,
    required this.hardTitle,
    required this.hardBody,
    required this.rememberTitle,
    required this.rememberBody,
    required this.readyTitle,
    required this.readyBody,
  });

  final String skip;
  final String next;
  final String letsGo;
  final String welcomeTitle;
  final String welcomeBody;
  final String shortTitle;
  final String shortBody;
  final String curlyTitle;
  final String curlyBody;
  final String normalTitle;
  final String normalBody;
  final String hardTitle;
  final String hardBody;

  /// The memory mechanic's player-facing name and explanation.
  final String rememberTitle;
  final String rememberBody;
  final String readyTitle;
  final String readyBody;
}

final class BrandScope extends InheritedWidget {
  const BrandScope({super.key, required this.brand, required super.child});

  final AppBrand brand;

  @override
  bool updateShouldNotify(BrandScope oldWidget) => brand != oldWidget.brand;
}
