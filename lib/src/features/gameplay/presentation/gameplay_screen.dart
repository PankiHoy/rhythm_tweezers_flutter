import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

import '../../../core/audio/ui_audio.dart';
import '../../../core/skin/game_skin.dart';
import '../../../core/ui/transitions/wipe_transition.dart';
import '../../levels/domain/level_id.dart';
import 'gameplay_state.dart';
import 'gameplay_view_model.dart';
import 'widgets/gameplay_overlay.dart';
import 'widgets/garden_stage.dart';

final class GameplayScreen extends StatefulWidget {
  const GameplayScreen({
    super.key,
    required this.levelId,
    required this.createViewModel,
    required this.sprites,
    required this.onExit,
  });

  final LevelId levelId;
  final GameplayViewModelFactory createViewModel;
  final StageSpriteSet sprites;

  /// Leaves gameplay; navigation is owned by the app router.
  final VoidCallback onExit;

  @override
  State<GameplayScreen> createState() => _GameplayScreenState();
}

class _GameplayScreenState extends State<GameplayScreen>
    with TickerProviderStateMixin, WidgetsBindingObserver {
  late final GameplayViewModel _viewModel = widget.createViewModel(
    widget.levelId,
  );
  late final Ticker _ticker = createTicker((_) => _viewModel.onFrame());
  // Same timing as the iris that brought the player into the level.
  late final AnimationController _wipe = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1100),
  );
  WipeShape? _wipeShape;
  var _started = false;
  int? _activePointer;
  late final UiAudio _uiAudio = UiAudioScope.of(context);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _viewModel.uiState.addListener(_syncTicker);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    // The level's own music takes over; the menu loop returns on exit.
    _uiAudio.suspendMenuMusic();
    unawaited(_viewModel.prepare());
  }

  /// Closes the iris over the current run, restarts behind the cover, then
  /// opens it on the fresh stage.
  Future<void> _replay() async {
    if (_wipeShape != null) return;
    setState(() => _wipeShape = WipeShape.random());
    try {
      await _wipe.animateTo(WipeCover.covered);
      if (!mounted) return;
      final restarted = Completer<void>();
      void onState() {
        if (!restarted.isCompleted) restarted.complete();
      }

      _viewModel.uiState.addListener(onState);
      unawaited(_viewModel.replay());
      // Never leave the screen covered if the restart stalls.
      await restarted.future.timeout(
        const Duration(seconds: 2),
        onTimeout: () {},
      );
      _viewModel.uiState.removeListener(onState);
      if (!mounted) return;
      await _wipe.forward();
    } on TickerCanceled {
      return;
    }
    if (!mounted) return;
    _wipe.value = 0;
    setState(() => _wipeShape = null);
  }

  void _syncTicker() {
    final shouldTick = _viewModel.phase == GameplayPhase.playing;
    if (shouldTick && !_ticker.isActive) {
      _ticker.start();
    } else if (!shouldTick && _ticker.isActive) {
      _ticker.stop();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _viewModel.uiState.removeListener(_syncTicker);
    _ticker.dispose();
    _wipe.dispose();
    _viewModel.dispose();
    _uiAudio.resumeMenuMusic();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    switch (state) {
      case AppLifecycleState.inactive:
      case AppLifecycleState.hidden:
      case AppLifecycleState.paused:
      case AppLifecycleState.detached:
        _activePointer = null;
        unawaited(_viewModel.pause());
      case AppLifecycleState.resumed:
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        fit: StackFit.expand,
        children: [
          Listener(
            behavior: HitTestBehavior.opaque,
            onPointerDown: (event) {
              if (_activePointer != null) return;
              _activePointer = event.pointer;
              _viewModel.press();
            },
            onPointerUp: (event) {
              if (_activePointer != event.pointer) return;
              _activePointer = null;
              _viewModel.release();
            },
            onPointerCancel: (event) {
              if (_activePointer != event.pointer) return;
              _activePointer = null;
              _viewModel.release();
            },
            child: GardenStage(
              scene: _viewModel.stage,
              repaint: _viewModel.frameRepaint,
              sprites: widget.sprites,
            ),
          ),
          GameplayOverlay(
            viewModel: _viewModel,
            onReplay: () => unawaited(_replay()),
            onExit: widget.onExit,
          ),
          if (_wipeShape case final shape?)
            AbsorbPointer(
              child: WipeCover(animation: _wipe, shape: shape),
            ),
        ],
      ),
    );
  }
}
