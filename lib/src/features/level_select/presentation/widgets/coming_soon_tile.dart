import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../core/audio/ui_audio.dart';
import '../../../../core/branding/app_brand.dart';
import 'level_plaque.dart';
import 'level_tile_art.dart';

/// Teaser after the last level: the next vegetable as a silhouette that
/// wiggles when poked.
final class ComingSoonTile extends StatefulWidget {
  const ComingSoonTile({
    super.key,
    required this.number,
    required this.side,
    required this.tilt,
  });

  final int number;
  final double side;
  final double tilt;

  @override
  State<ComingSoonTile> createState() => _ComingSoonTileState();
}

class _ComingSoonTileState extends State<ComingSoonTile>
    with SingleTickerProviderStateMixin {
  late final AnimationController _wiggle = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 500),
  );

  @override
  void dispose() {
    _wiggle.dispose();
    super.dispose();
  }

  void _poke() {
    UiAudioScope.of(context).play(UiSound.tap);
    unawaited(HapticFeedback.selectionClick());
    unawaited(_wiggle.forward(from: 0));
  }

  @override
  Widget build(BuildContext context) {
    final copy = AppBrand.of(context).menu;
    final side = widget.side;
    return Semantics(
      label: copy.comingSoon,
      excludeSemantics: true,
      child: GestureDetector(
        onTapDown: (_) => _poke(),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            AnimatedBuilder(
              animation: _wiggle,
              builder: (context, child) => Transform.rotate(
                angle:
                    widget.tilt +
                    math.sin(_wiggle.value * math.pi * 4) *
                        0.08 *
                        (1 - _wiggle.value),
                child: child,
              ),
              child: Padding(
                padding: const EdgeInsets.only(
                  bottom: LevelTileArt.restingDepth,
                ),
                child: SizedBox.square(
                  dimension: side,
                  child: LevelTileArt(
                    number: widget.number,
                    mode: LevelTileMode.comingSoon,
                    depth: LevelTileArt.restingDepth,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 12),
            LevelPlaque(
              title: copy.comingSoon,
              subtitle: copy.moreLevels,
              locked: true,
              width: side + 20,
            ),
          ],
        ),
      ),
    );
  }
}
