import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

import '../../../../core/skin/game_skin.dart';
import '../gameplay_state.dart';
import '../gameplay_view_model.dart';
import 'garden_stage.dart';

/// The playable part of a level screen: the stage, single-finger input, the
/// frame ticker while a run is playing, and a pause when the app leaves the
/// foreground.
///
/// The [viewModel] belongs to the parent screen, which decides what is drawn
/// over the stage.
final class PlayableStage extends StatefulWidget {
  const PlayableStage({
    super.key,
    required this.viewModel,
    required this.sprites,
  });

  final GameplayViewModel viewModel;
  final StageSpriteSet sprites;

  @override
  State<PlayableStage> createState() => _PlayableStageState();
}

class _PlayableStageState extends State<PlayableStage>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  late final Ticker _ticker = createTicker((_) => widget.viewModel.onFrame());
  int? _activePointer;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    widget.viewModel.uiState.addListener(_syncTicker);
    _syncTicker();
  }

  void _syncTicker() {
    final shouldTick = widget.viewModel.phase == GameplayPhase.playing;
    if (shouldTick && !_ticker.isActive) {
      _ticker.start();
    } else if (!shouldTick && _ticker.isActive) {
      _ticker.stop();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    widget.viewModel.uiState.removeListener(_syncTicker);
    _ticker.dispose();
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
        unawaited(widget.viewModel.pause());
      case AppLifecycleState.resumed:
        break;
    }
  }

  void _release(PointerEvent event) {
    if (_activePointer != event.pointer) return;
    _activePointer = null;
    widget.viewModel.release();
  }

  @override
  Widget build(BuildContext context) => Listener(
    behavior: HitTestBehavior.opaque,
    onPointerDown: (event) {
      if (_activePointer != null) return;
      _activePointer = event.pointer;
      widget.viewModel.press();
    },
    onPointerUp: _release,
    onPointerCancel: _release,
    child: GardenStage(
      scene: widget.viewModel.stage,
      repaint: widget.viewModel.frameRepaint,
      sprites: widget.sprites,
    ),
  );
}
