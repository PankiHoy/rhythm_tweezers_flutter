import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

import 'game_controller.dart';
import 'widgets/game_overlay.dart';
import 'widgets/garden_stage.dart';

class GameScreen extends StatefulWidget {
  const GameScreen({super.key, required this.createController});

  final GameController Function() createController;

  @override
  State<GameScreen> createState() => _GameScreenState();
}

class _GameScreenState extends State<GameScreen>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  late final GameController _controller = widget.createController();
  late final Ticker _ticker = createTicker((_) => _controller.onFrame());
  var _started = false;
  int? _activePointer;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _controller.addListener(_syncTicker);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    unawaited(_bootstrap());
  }

  Future<void> _bootstrap() async {
    await _controller.prepare();
  }

  void _syncTicker() {
    final shouldTick = _controller.phase == GamePhase.playing;
    if (shouldTick && !_ticker.isActive) {
      _ticker.start();
    } else if (!shouldTick && _ticker.isActive) {
      _ticker.stop();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _controller.removeListener(_syncTicker);
    _ticker.dispose();
    _controller.dispose();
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
        unawaited(_controller.pause());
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
              _controller.press();
            },
            onPointerUp: (event) {
              if (_activePointer != event.pointer) return;
              _activePointer = null;
              _controller.release();
            },
            onPointerCancel: (event) {
              if (_activePointer != event.pointer) return;
              _activePointer = null;
              _controller.release();
            },
            child: GardenStage(controller: _controller),
          ),
          GameOverlay(controller: _controller),
        ],
      ),
    );
  }
}
