import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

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
  });

  final LevelId levelId;
  final GameplayViewModelFactory createViewModel;

  @override
  State<GameplayScreen> createState() => _GameplayScreenState();
}

class _GameplayScreenState extends State<GameplayScreen>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  late final GameplayViewModel _viewModel = widget.createViewModel(
    widget.levelId,
  );
  late final Ticker _ticker = createTicker((_) => _viewModel.onFrame());
  var _started = false;
  int? _activePointer;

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
    unawaited(_bootstrap());
  }

  Future<void> _bootstrap() async {
    await _viewModel.prepare();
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
    _viewModel.dispose();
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
            child: GardenStage(viewModel: _viewModel),
          ),
          GameplayOverlay(viewModel: _viewModel),
        ],
      ),
    );
  }
}
