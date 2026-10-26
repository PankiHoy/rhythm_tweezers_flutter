import 'dart:async';

import 'package:flutter/material.dart';

import '../../../../core/branding/app_brand.dart';
import '../../../levels/presentation/level_names.dart';
import '../gameplay_state.dart';
import '../gameplay_view_model.dart';
import 'cleared_celebration.dart';
import 'count_in_label.dart';
import 'gameplay_error_view.dart';
import 'level_title_card.dart';
import 'pause_menu.dart';
import 'results_view.dart';
import 'vegetable_counter.dart';

/// Non-gameplay UI rebuilds only on coarse state transitions, never per frame.
final class GameplayOverlay extends StatelessWidget {
  const GameplayOverlay({
    super.key,
    required this.viewModel,
    required this.onReplay,
    required this.onExit,
  });

  final GameplayViewModel viewModel;

  /// Restarts the level from the top.
  final VoidCallback onReplay;
  final VoidCallback onExit;

  static const _hudPhases = {
    GameplayPhase.reveal,
    GameplayPhase.ready,
    GameplayPhase.playing,
    GameplayPhase.paused,
  };

  @override
  Widget build(BuildContext context) => ValueListenableBuilder<GameplayUiState>(
    valueListenable: viewModel.uiState,
    builder: (context, state, _) => Stack(
      fit: StackFit.expand,
      children: [
        if (_hudPhases.contains(state.phase))
          IgnorePointer(
            child: SafeArea(
              minimum: const EdgeInsets.fromLTRB(18, 0, 18, 12),
              child: Align(
                alignment: Alignment.bottomLeft,
                child: VegetableCounter(hud: viewModel.hud),
              ),
            ),
          ),
        // Mounted only while visible, and the spinner leaves with the loading
        // phase, so nothing here schedules frames during play.
        if (state.phase == GameplayPhase.loading ||
            state.phase == GameplayPhase.reveal)
          IgnorePointer(
            ignoring: state.phase != GameplayPhase.loading,
            child: AnimatedOpacity(
              opacity: state.phase == GameplayPhase.loading ? 1 : 0,
              duration: const Duration(milliseconds: 750),
              curve: Curves.easeOutCubic,
              child: LevelTitleCard(
                title: viewModel.level?.displayName(AppBrand.of(context).menu),
                levelNumber: viewModel.level?.number,
                loading: state.phase == GameplayPhase.loading,
                mode: viewModel.mode,
              ),
            ),
          ),
        if (state.countIn case final cue?) CountInLabel(cue: cue),
        if (state.phase == GameplayPhase.playing)
          PauseButton(onPause: () => unawaited(viewModel.pause())),
        if (state.phase == GameplayPhase.paused)
          PauseMenu(
            onResume: () => unawaited(viewModel.resume()),
            onReplay: onReplay,
            onExit: onExit,
          ),
        if (state.phase == GameplayPhase.cleared)
          ClearedCelebration(
            perfect: viewModel.review?.result.isPerfect ?? false,
          ),
        if (state.phase == GameplayPhase.results)
          if (viewModel.review case final review?)
            ResultsView(
              review: review,
              recorded: viewModel.recordedResult,
              onRetry: onReplay,
              onExit: onExit,
            ),
        if (state.phase == GameplayPhase.error)
          GameplayErrorView(
            message: state.failure?.message,
            onRetry: () => unawaited(viewModel.retry()),
            onExit: onExit,
          ),
      ],
    ),
  );
}
