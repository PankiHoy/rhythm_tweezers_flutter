import 'dart:async';

import 'package:flutter/material.dart';

import '../game_controller.dart';

/// Non-gameplay UI that rebuilds only when its small state signature changes.
class GameOverlay extends StatefulWidget {
  const GameOverlay({super.key, required this.controller});

  final GameController controller;

  @override
  State<GameOverlay> createState() => _GameOverlayState();
}

class _GameOverlayState extends State<GameOverlay> {
  late _OverlayStateSignature _signature;

  @override
  void initState() {
    super.initState();
    _signature = _readSignature();
    widget.controller.addListener(_sync);
  }

  @override
  void didUpdateWidget(covariant GameOverlay oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller == widget.controller) return;
    oldWidget.controller.removeListener(_sync);
    widget.controller.addListener(_sync);
    _signature = _readSignature();
  }

  _OverlayStateSignature _readSignature() => _OverlayStateSignature(
    widget.controller.phase,
    widget.controller.countIn,
    widget.controller.errorMessage,
  );

  void _sync() {
    final next = _readSignature();
    if (next == _signature || !mounted) return;
    setState(() => _signature = next);
  }

  @override
  void dispose() {
    widget.controller.removeListener(_sync);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final controller = widget.controller;
    return Stack(
      fit: StackFit.expand,
      children: [
        IgnorePointer(
          child: AnimatedOpacity(
            opacity: controller.phase == GamePhase.loading ? 1 : 0,
            duration: const Duration(milliseconds: 750),
            curve: Curves.easeOutCubic,
            child: const ColoredBox(
              color: Color(0xFF171218),
              child: _SplashMark(),
            ),
          ),
        ),
        if (controller.countIn case final message?)
          _CountInLabel(message: message),
        if (controller.phase == GamePhase.playing)
          _PauseButton(controller: controller),
        if (controller.phase == GamePhase.paused)
          _PauseOverlay(controller: controller),
        if (controller.phase == GamePhase.results)
          _ResultCard(controller: controller),
        if (controller.phase == GamePhase.error)
          _ErrorOverlay(message: controller.errorMessage),
      ],
    );
  }
}

@immutable
class _OverlayStateSignature {
  const _OverlayStateSignature(this.phase, this.countIn, this.errorMessage);

  final GamePhase phase;
  final String? countIn;
  final String? errorMessage;

  @override
  bool operator ==(Object other) =>
      other is _OverlayStateSignature &&
      phase == other.phase &&
      countIn == other.countIn &&
      errorMessage == other.errorMessage;

  @override
  int get hashCode => Object.hash(phase, countIn, errorMessage);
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
  const _PauseButton({required this.controller});

  final GameController controller;

  @override
  Widget build(BuildContext context) => SafeArea(
    child: Align(
      alignment: Alignment.topRight,
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: IconButton.filledTonal(
          onPressed: () => unawaited(controller.pause()),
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
  const _PauseOverlay({required this.controller});

  final GameController controller;

  @override
  Widget build(BuildContext context) => ColoredBox(
    color: const Color(0x99171218),
    child: Center(
      child: IconButton.filled(
        onPressed: () => unawaited(controller.resume()),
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
  const _ErrorOverlay({required this.message});

  final String? message;

  @override
  Widget build(BuildContext context) => ColoredBox(
    color: const Color(0xE6171218),
    child: Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Text(
          'Could not load the level\n${message ?? ''}',
          textAlign: TextAlign.center,
          style: const TextStyle(color: Colors.white, fontSize: 16),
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
  const _ResultCard({required this.controller});

  final GameController controller;

  @override
  Widget build(BuildContext context) {
    final session = controller.session!;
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
                controller.resultTitle,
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
                onPressed: controller.replay,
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
