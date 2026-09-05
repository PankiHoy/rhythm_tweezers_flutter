import 'dart:async';

import 'package:flutter/material.dart';

import '../gameplay_state.dart';
import '../gameplay_view_model.dart';
import '../rendering/garden_assets.dart';
import '../rendering/garden_painter.dart';

/// Stage host responsible only for asset lifetime and the one-frame pluck pulse.
final class GardenStage extends StatefulWidget {
  const GardenStage({super.key, required this.viewModel});

  final GameplayViewModel viewModel;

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
    _lastPluckEffectSerial = widget.viewModel.pluckEffectEvent?.serial ?? 0;
    widget.viewModel.frameRepaint.addListener(_capturePluckEffect);
    unawaited(_loadAssets());
  }

  @override
  void didUpdateWidget(covariant GardenStage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.viewModel == widget.viewModel) return;
    oldWidget.viewModel.frameRepaint.removeListener(_capturePluckEffect);
    _pluckEffectFrame.value = null;
    _lastPluckEffectSerial = widget.viewModel.pluckEffectEvent?.serial ?? 0;
    widget.viewModel.frameRepaint.addListener(_capturePluckEffect);
  }

  void _capturePluckEffect() {
    final event = widget.viewModel.pluckEffectEvent;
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
    widget.viewModel.frameRepaint.removeListener(_capturePluckEffect);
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
    return Stack(
      fit: StackFit.expand,
      children: [
        RawImage(
          image: assets.background,
          fit: BoxFit.cover,
          filterQuality: FilterQuality.medium,
        ),
        RepaintBoundary(
          child: CustomPaint(
            painter: GardenPainter(widget.viewModel, assets, _pluckEffectFrame),
            isComplex: true,
            willChange: true,
          ),
        ),
      ],
    );
  }
}
