import 'dart:async';

import 'package:flutter/material.dart';

import '../../../../core/skin/game_skin.dart';
import '../rendering/garden_assets.dart';
import '../rendering/garden_painter.dart';
import '../rendering/stage_background_painter.dart';
import '../stage/pluck_effect_event.dart';
import '../stage/stage_scene_view.dart';
import 'stage_art_scope.dart';

/// Stage host responsible only for asset lifetime and the one-frame pluck pulse.
final class GardenStage extends StatefulWidget {
  const GardenStage({
    super.key,
    required this.scene,
    required this.repaint,
    required this.sprites,
  });

  final StageSceneView scene;

  /// Fires once per gameplay frame and on every judged input.
  final Listenable repaint;
  final StageSpriteSet sprites;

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
    _lastPluckEffectSerial = widget.scene.pluckEffectEvent?.serial ?? 0;
    widget.repaint.addListener(_capturePluckEffect);
  }

  var _loadStarted = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_loadStarted) return;
    _loadStarted = true;
    unawaited(_loadAssets(StageArtScope.maybeOf(context)?.value));
  }

  @override
  void didUpdateWidget(covariant GardenStage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.scene == widget.scene &&
        oldWidget.repaint == widget.repaint) {
      return;
    }
    oldWidget.repaint.removeListener(_capturePluckEffect);
    _pluckEffectFrame.value = null;
    _lastPluckEffectSerial = widget.scene.pluckEffectEvent?.serial ?? 0;
    widget.repaint.addListener(_capturePluckEffect);
  }

  void _capturePluckEffect() {
    final event = widget.scene.pluckEffectEvent;
    if (event == null || event.serial == _lastPluckEffectSerial) return;
    _lastPluckEffectSerial = event.serial;
    _pluckEffectFrame.value = event;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || _pluckEffectFrame.value?.serial != event.serial) return;
      _pluckEffectFrame.value = null;
    });
  }

  /// Borrows the app's decoded art when available, so only the gameplay-only
  /// atlases are decoded while the level loads.
  Future<void> _loadAssets(StageArt? shared) async {
    try {
      final loaded = await GardenAssets.load(widget.sprites, shared: shared);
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
    widget.repaint.removeListener(_capturePluckEffect);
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
        RepaintBoundary(
          child: CustomPaint(
            painter: StageBackgroundPainter(assets.background),
          ),
        ),
        RepaintBoundary(
          child: CustomPaint(
            painter: GardenPainter(
              scene: widget.scene,
              assets: assets,
              pluckEffectFrame: _pluckEffectFrame,
              repaint: widget.repaint,
            ),
            isComplex: true,
            willChange: true,
          ),
        ),
      ],
    );
  }
}
