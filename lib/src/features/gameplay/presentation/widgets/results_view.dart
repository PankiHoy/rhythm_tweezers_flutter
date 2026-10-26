import 'package:flutter/material.dart';

import '../../../../core/audio/ui_audio.dart';
import '../../../../core/branding/app_brand.dart';
import '../../../../core/ui/theme/rhythm_theme.dart';
import '../../../levels/domain/game_mode.dart';
import '../../../levels/presentation/level_names.dart';
import '../../../progress/application/level_progress_store.dart';
import '../../../progress/domain/level_result.dart';
import '../../../progress/presentation/rank_presentation.dart';
import '../../domain/performance_review.dart';
import 'results/judge_remark_text.dart';
import 'results/judge_remarks.dart';
import 'results/rank_stamp.dart';
import 'results/result_actions.dart';

/// Judge-style result screen: a name tag, remarks revealed one at a time,
/// then a rank stamp. One controller drives every step; tapping skips ahead.
final class ResultsView extends StatefulWidget {
  const ResultsView({
    super.key,
    required this.review,
    required this.recorded,
    required this.onRetry,
    required this.onExit,
  });

  final PerformanceReview review;
  final RecordedResult? recorded;
  final VoidCallback onRetry;
  final VoidCallback onExit;

  @override
  State<ResultsView> createState() => _ResultsViewState();
}

class _ResultsViewState extends State<ResultsView>
    with SingleTickerProviderStateMixin {
  static const _tagAt = 300;
  static const _firstLineAt = 800;
  static const _lineStep = 850;
  static const _stampDelay = 500;
  static const _stampLength = 550;
  static const _actionsDelay = 350;

  late final int _lineCount = widget.review.remarks.length;
  late final int _stampAt = _firstLineAt + _lineCount * _lineStep + _stampDelay;
  late final int _actionsAt = _stampAt + _stampLength + _actionsDelay;
  late final int _totalMs = _actionsAt + 300;
  late final AnimationController _timeline = AnimationController(
    vsync: this,
    duration: Duration(milliseconds: _totalMs),
  )..forward();

  Animation<double> _interval(int startMs, int lengthMs, Curve curve) =>
      CurvedAnimation(
        parent: _timeline,
        curve: Interval(
          startMs / _totalMs,
          ((startMs + lengthMs) / _totalMs).clamp(0.0, 1.0),
          curve: curve,
        ),
      );

  late final Animation<double> _tag = _interval(_tagAt, 300, Curves.easeOut);
  late final List<Animation<double>> _lines = [
    for (var index = 0; index < _lineCount; index++)
      _interval(_firstLineAt + index * _lineStep, 380, Curves.easeOutCubic),
  ];
  late final Animation<double> _stampFade = _interval(
    _stampAt,
    120,
    Curves.linear,
  );
  late final Animation<double> _stampScale = Tween(
    begin: 2.2,
    end: 1.0,
  ).animate(_interval(_stampAt, _stampLength, Curves.elasticOut));
  late final Animation<double> _actions = _interval(
    _actionsAt,
    300,
    Curves.easeOut,
  );

  /// The celebration ends on a white flash; the results fade in from it.
  late final Animation<double> _flashOut = ReverseAnimation(
    _interval(0, 350, Curves.easeOut),
  );

  /// Sound cues in timeline order, fired as the controller passes them.
  late final List<(int, UiSound)> _cues = [
    for (var index = 0; index < _lineCount; index++)
      (_firstLineAt + index * _lineStep, UiSound.resultLine),
    (_stampAt, _rankSound(widget.review.result)),
  ];
  var _nextCue = 0;
  late final UiAudio _audio = UiAudioScope.of(context);

  @override
  void initState() {
    super.initState();
    _timeline.addListener(_fireDueCues);
  }

  void _fireDueCues() {
    final elapsedMs = _timeline.value * _totalMs;
    while (_nextCue < _cues.length && _cues[_nextCue].$1 <= elapsedMs) {
      _audio.play(_cues[_nextCue].$2);
      _nextCue++;
    }
  }

  @override
  void dispose() {
    _timeline
      ..removeListener(_fireDueCues)
      ..dispose();
    super.dispose();
  }

  void _skip() {
    if (!_timeline.isAnimating) return;
    // Skipping jumps straight to the stamp and plays only its sound.
    _nextCue = _cues.length - 1;
    _timeline.value = 1;
  }

  static UiSound _rankSound(LevelResult result) {
    if (result.isPerfect) return UiSound.rankPerfect;
    return switch (result.rank) {
      PerformanceRank.tryAgain => UiSound.rankTryAgain,
      PerformanceRank.ok => UiSound.rankOk,
      PerformanceRank.superb => UiSound.rankSuperb,
    };
  }

  @override
  Widget build(BuildContext context) {
    final brand = AppBrand.of(context);
    final palette = RhythmPalette.of(context);
    final review = widget.review;
    final result = review.result;
    final unlocked = widget.recorded?.newlyUnlocked ?? const [];
    final openedHard =
        widget.recorded?.newlyOpenedModes.contains(GameMode.hard) ?? false;

    final screen = GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: _skip,
      child: ColoredBox(
        color: palette.results,
        child: SafeArea(
          minimum: const EdgeInsets.fromLTRB(36, 24, 36, 20),
          child: Stack(
            children: [
              Align(
                alignment: Alignment.topLeft,
                child: FadeTransition(
                  opacity: _tag,
                  child: JudgeNameTag(label: brand.judgeName),
                ),
              ),
              Align(
                alignment: const Alignment(-0.55, -0.2),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    for (var index = 0; index < _lineCount; index++)
                      JudgeRemarkLine(
                        animation: _lines[index],
                        text: brand.judge.lineFor(review.remarks[index]),
                        color: palette.onResults,
                      ),
                  ],
                ),
              ),
              Align(
                alignment: Alignment.bottomRight,
                child: FadeTransition(
                  opacity: _stampFade,
                  child: ScaleTransition(
                    scale: _stampScale,
                    child: RankStamp(
                      label: rankLabel(
                        brand.ranks,
                        result.rank,
                        perfect: result.isPerfect,
                      ),
                      color: rankColor(
                        palette,
                        result.rank,
                        perfect: result.isPerfect,
                      ),
                      perfect: result.isPerfect,
                      footer: widget.recorded?.isNewBest ?? false
                          ? '${brand.menu.newBest}  ${result.score}'
                          : '${result.score}',
                    ),
                  ),
                ),
              ),
              Align(
                alignment: Alignment.bottomLeft,
                child: FadeTransition(
                  opacity: _actions,
                  child: ResultActions(
                    enabled: _actions,
                    unlockedBanner: unlocked.isNotEmpty
                        ? brand.menu.unlocked(
                            unlocked.first.displayName(brand.menu),
                          )
                        : openedHard
                        ? brand.menu.hardUnlocked
                        : null,
                    retryLabel: brand.menu.retry,
                    exitLabel: brand.menu.levels,
                    onRetry: widget.onRetry,
                    onExit: widget.onExit,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
    return Stack(
      fit: StackFit.expand,
      children: [
        screen,
        IgnorePointer(
          child: FadeTransition(
            opacity: _flashOut,
            child: ColoredBox(color: palette.surface),
          ),
        ),
      ],
    );
  }
}
