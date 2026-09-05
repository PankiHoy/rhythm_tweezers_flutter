import 'dart:async';

import 'package:flutter/material.dart';

import '../gameplay_state.dart';
import '../gameplay_view_model.dart';

/// Non-gameplay UI rebuilds only on coarse state transitions, never per frame.
final class GameplayOverlay extends StatelessWidget {
  const GameplayOverlay({super.key, required this.viewModel});

  final GameplayViewModel viewModel;

  @override
  Widget build(BuildContext context) => ValueListenableBuilder<GameplayUiState>(
    valueListenable: viewModel.uiState,
    builder: (context, state, _) => Stack(
      fit: StackFit.expand,
      children: [
        IgnorePointer(
          child: AnimatedOpacity(
            opacity: state.phase == GameplayPhase.loading ? 1 : 0,
            duration: const Duration(milliseconds: 750),
            curve: Curves.easeOutCubic,
            child: const ColoredBox(
              color: Color(0xFF171218),
              child: _SplashMark(),
            ),
          ),
        ),
        if (state.countIn case final message?) _CountInLabel(message: message),
        if (state.phase == GameplayPhase.playing)
          _PauseButton(viewModel: viewModel),
        if (state.phase == GameplayPhase.paused)
          _PauseOverlay(viewModel: viewModel),
        if (state.phase == GameplayPhase.results)
          _ResultCard(viewModel: viewModel),
        if (state.phase == GameplayPhase.error)
          _ErrorOverlay(
            message: state.failure?.message,
            onRetry: () => unawaited(viewModel.retry()),
          ),
      ],
    ),
  );
}

class _CountInLabel extends StatelessWidget {
  const _CountInLabel({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) => IgnorePointer(
    child: Center(
      child: Text(
        message,
        style: const TextStyle(
          color: Colors.white,
          fontSize: 58,
          fontWeight: FontWeight.w900,
          letterSpacing: 3,
          shadows: [
            Shadow(
              color: Color(0x88000000),
              blurRadius: 14,
              offset: Offset(0, 4),
            ),
          ],
        ),
      ),
    ),
  );
}

class _PauseButton extends StatelessWidget {
  const _PauseButton({required this.viewModel});

  final GameplayViewModel viewModel;

  @override
  Widget build(BuildContext context) => SafeArea(
    child: Align(
      alignment: Alignment.topRight,
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: IconButton.filledTonal(
          onPressed: () => unawaited(viewModel.pause()),
          tooltip: 'Pause',
          iconSize: 28,
          style: IconButton.styleFrom(
            backgroundColor: const Color(0xAAFFF7F9),
            foregroundColor: const Color(0xFF402533),
          ),
          icon: const Icon(Icons.pause_rounded),
        ),
      ),
    ),
  );
}

class _PauseOverlay extends StatelessWidget {
  const _PauseOverlay({required this.viewModel});

  final GameplayViewModel viewModel;

  @override
  Widget build(BuildContext context) => ColoredBox(
    color: const Color(0x99171218),
    child: Center(
      child: IconButton.filled(
        onPressed: () => unawaited(viewModel.resume()),
        tooltip: 'Resume',
        iconSize: 52,
        padding: const EdgeInsets.all(22),
        style: IconButton.styleFrom(
          backgroundColor: const Color(0xFFFFF7F9),
          foregroundColor: const Color(0xFF402533),
        ),
        icon: const Icon(Icons.play_arrow_rounded),
      ),
    ),
  );
}

class _ErrorOverlay extends StatelessWidget {
  const _ErrorOverlay({required this.message, required this.onRetry});

  final String? message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) => ColoredBox(
    color: const Color(0xE6171218),
    child: Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              message ?? 'Could not start the level',
              textAlign: TextAlign.center,
              style: const TextStyle(color: Colors.white, fontSize: 16),
            ),
            const SizedBox(height: 20),
            FilledButton.icon(
              onPressed: onRetry,
              icon: const Icon(Icons.refresh_rounded),
              label: const Text('Retry'),
            ),
          ],
        ),
      ),
    ),
  );
}

class _SplashMark extends StatelessWidget {
  const _SplashMark();

  @override
  Widget build(BuildContext context) => const Center(
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(Icons.content_cut_rounded, color: Color(0xFFFF98BE), size: 62),
        SizedBox(height: 18),
        Text(
          'RHYTHM\nTWEEZERS',
          textAlign: TextAlign.center,
          style: TextStyle(
            color: Colors.white,
            fontSize: 28,
            height: 0.9,
            fontWeight: FontWeight.w900,
            letterSpacing: 4,
          ),
        ),
        SizedBox(height: 28),
        SizedBox(
          width: 22,
          height: 22,
          child: CircularProgressIndicator(
            strokeWidth: 2.5,
            color: Color(0xFFFF98BE),
          ),
        ),
      ],
    ),
  );
}

class _ResultCard extends StatelessWidget {
  const _ResultCard({required this.viewModel});

  final GameplayViewModel viewModel;

  @override
  Widget build(BuildContext context) {
    final session = viewModel.session!;
    return ColoredBox(
      color: const Color(0xB3171218),
      child: Center(
        child: Container(
          width: 300,
          padding: const EdgeInsets.fromLTRB(28, 28, 28, 20),
          decoration: BoxDecoration(
            color: const Color(0xFFFFF7F9),
            borderRadius: BorderRadius.circular(30),
            boxShadow: const [BoxShadow(color: Colors.black38, blurRadius: 30)],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                viewModel.resultTitle,
                style: const TextStyle(
                  color: Color(0xFF402533),
                  fontSize: 34,
                  fontWeight: FontWeight.w900,
                ),
              ),
              const SizedBox(height: 16),
              Text(
                '${(session.score * 100).round()}%',
                style: const TextStyle(
                  color: Color(0xFFFF5A96),
                  fontSize: 54,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                '${session.perfectCount} perfect  •  ${session.nearCount} near  •  ${session.missCount} miss',
                textAlign: TextAlign.center,
                style: const TextStyle(color: Color(0xFF765E69), fontSize: 13),
              ),
              const SizedBox(height: 14),
              IconButton.filled(
                onPressed: viewModel.replay,
                iconSize: 30,
                tooltip: 'Replay',
                icon: const Icon(Icons.replay_rounded),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
