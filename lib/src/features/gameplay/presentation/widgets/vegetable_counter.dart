import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../../../../core/ui/theme/rhythm_theme.dart';
import '../../../../core/ui/widgets/onion_mascot.dart';
import '../../../../core/ui/widgets/outlined_text.dart';
import '../gameplay_state.dart';

/// Bottom-left counter of vegetables still to come, including the current one.
///
/// It rebuilds only when the count changes. The pop on change is a transform
/// animation of an already-laid-out subtree, so it never touches the stage.
final class VegetableCounter extends StatefulWidget {
  const VegetableCounter({super.key, required this.hud});

  final ValueListenable<GameplayHudState> hud;

  @override
  State<VegetableCounter> createState() => _VegetableCounterState();
}

class _VegetableCounterState extends State<VegetableCounter>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pop = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 240),
  );
  late final Animation<double> _scale = TweenSequence([
    TweenSequenceItem(
      tween: Tween(
        begin: 1.0,
        end: 1.28,
      ).chain(CurveTween(curve: Curves.easeOut)),
      weight: 35,
    ),
    TweenSequenceItem(
      tween: Tween(
        begin: 1.28,
        end: 1.0,
      ).chain(CurveTween(curve: Curves.easeInOutBack)),
      weight: 65,
    ),
  ]).animate(_pop);
  late int _lastRemaining = widget.hud.value.remaining;

  @override
  void initState() {
    super.initState();
    widget.hud.addListener(_onHudChanged);
  }

  @override
  void didUpdateWidget(covariant VegetableCounter oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.hud == widget.hud) return;
    oldWidget.hud.removeListener(_onHudChanged);
    widget.hud.addListener(_onHudChanged);
    _lastRemaining = widget.hud.value.remaining;
  }

  void _onHudChanged() {
    final remaining = widget.hud.value.remaining;
    if (remaining < _lastRemaining) _pop.forward(from: 0);
    _lastRemaining = remaining;
  }

  @override
  void dispose() {
    widget.hud.removeListener(_onHudChanged);
    _pop.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final palette = RhythmPalette.of(context);
    return RepaintBoundary(
      child: Row(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          OnionMascot(size: 46, halo: palette.surface),
          const SizedBox(width: 10),
          ScaleTransition(
            scale: _scale,
            alignment: Alignment.centerLeft,
            child: ValueListenableBuilder<GameplayHudState>(
              valueListenable: widget.hud,
              builder: (context, hud, _) => Semantics(
                liveRegion: true,
                label: '${hud.remaining} of ${hud.total} left',
                excludeSemantics: true,
                child: OutlinedText(
                  '${hud.remaining}',
                  style: RhythmType.display(48),
                  fill: palette.surface,
                  stroke: palette.ink,
                  strokeWidth: 8,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
