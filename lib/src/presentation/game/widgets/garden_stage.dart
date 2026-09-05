import 'dart:async';

import 'package:flutter/material.dart';

import '../game_controller.dart';
import '../rendering/garden_assets.dart';
import '../rendering/garden_painter.dart';

/// Stage host responsible only for asset lifetime and the one-frame pluck pulse.
class GardenStage extends StatefulWidget {
  const GardenStage({super.key, required this.controller});

  final GameController controller;

  @override
  State<GardenStage> createState() => _GardenStageState();
}

class _GardenStageState extends State<GardenStage> {
  GardenAssets? _assets;
  Object? _loadError;
  final ValueNotifier<PluckEffectEvent?> _pluckEffectFrame = ValueNotifier(
    null,
  );
  int _lastPluckEffectSerial = 0;

  @override
  void initState() {
    super.initState();
    _lastPluckEffectSerial = widget.controller.pluckEffectEvent?.serial ?? 0;
    widget.controller.addListener(_capturePluckEffect);
    unawaited(_loadAssets());
  }

  @override
  void didUpdateWidget(covariant GardenStage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller == widget.controller) return;
    oldWidget.controller.removeListener(_capturePluckEffect);
    _pluckEffectFrame.value = null;
    _lastPluckEffectSerial = widget.controller.pluckEffectEvent?.serial ?? 0;
    widget.controller.addListener(_capturePluckEffect);
  }

  void _capturePluckEffect() {
    final event = widget.controller.pluckEffectEvent;
    if (event == null || event.serial == _lastPluckEffectSerial) return;
    _lastPluckEffectSerial = event.serial;
    _pluckEffectFrame.value = event;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || _pluckEffectFrame.value?.serial != event.serial) return;
      _pluckEffectFrame.value = null;
    });
  }

  Future<void> _loadAssets() async {
    try {
      final loaded = await GardenAssets.load();
      if (!mounted) {
        loaded.dispose();
        return;
      }
      setState(() => _assets = loaded);
    } catch (error) {
      if (!mounted) return;
      setState(() => _loadError = error);
    }
  }

  @override
  void dispose() {
    widget.controller.removeListener(_capturePluckEffect);
    _pluckEffectFrame.dispose();
    _assets?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final assets = _assets;
    if (assets == null) {
      if (_loadError != null) {
        return const ColoredBox(
          color: Color(0xFF171218),
          child: Center(
            child: Text(
              'Could not load game graphics',
              style: TextStyle(color: Colors.white),
            ),
          ),
        );
      }
      return const ColoredBox(color: Color(0xFFFFC9DC));
    }
    return SizedBox.expand(
      child: RepaintBoundary(
        child: CustomPaint(
          painter: GardenPainter(widget.controller, assets, _pluckEffectFrame),
          isComplex: true,
          willChange: true,
        ),
      ),
    );
  }
}
