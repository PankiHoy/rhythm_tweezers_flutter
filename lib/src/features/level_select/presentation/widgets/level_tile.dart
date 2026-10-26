import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../core/audio/ui_audio.dart';
import '../../../../core/branding/app_brand.dart';
import '../../../../core/ui/theme/rhythm_theme.dart';
import '../../../levels/domain/game_mode.dart';
import '../../../levels/presentation/level_names.dart';
import '../../../levels/presentation/mode_presentation.dart';
import '../../../progress/presentation/rank_presentation.dart';
import '../level_select_view_model.dart';
import 'level_plaque.dart';
import 'level_tile_art.dart';

/// One selectable level: its sticker art, number badge, and a plaque with
/// the title and best Normal result; a corner badge marks a Hard clear.
/// Locked tiles shake instead of opening.
final class LevelTile extends StatefulWidget {
  const LevelTile({
    super.key,
    required this.tile,
    required this.side,
    required this.tilt,
    required this.onSelect,
  });

  final LevelTileState tile;
  final double side;
  final double tilt;
  final VoidCallback onSelect;

  @override
  State<LevelTile> createState() => _LevelTileState();
}

class _LevelTileState extends State<LevelTile>
    with SingleTickerProviderStateMixin {
  static const _depth = LevelTileArt.restingDepth;
  late final AnimationController _shake = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 420),
  );
  var _pressed = false;

  @override
  void dispose() {
    _shake.dispose();
    super.dispose();
  }

  void _setPressed(bool value) {
    if (_pressed != value) setState(() => _pressed = value);
  }

  /// Press feedback is immediate; the level opens on release.
  void _press() {
    _setPressed(true);
    final tile = widget.tile;
    UiAudioScope.of(context).play(
      tile.unlocked || !tile.entry.available ? UiSound.tap : UiSound.denied,
    );
  }

  void _activate() {
    if (widget.tile.unlocked) {
      unawaited(HapticFeedback.selectionClick());
      widget.onSelect();
    } else {
      unawaited(HapticFeedback.heavyImpact());
      unawaited(_shake.forward(from: 0));
    }
  }

  @override
  Widget build(BuildContext context) {
    final brand = AppBrand.of(context);
    final tile = widget.tile;
    final entry = tile.entry;
    final side = widget.side;
    final sink = _pressed ? _depth : 0.0;
    final hint = entry.available
        ? _lockHint(brand, tile)
        : brand.menu.comingSoon;
    final mode = !entry.available
        ? LevelTileMode.comingSoon
        : tile.unlocked
        ? LevelTileMode.open
        : LevelTileMode.locked;

    return Semantics(
      button: true,
      enabled: tile.unlocked,
      label: [
        entry.displayName(brand.menu),
        if (tile.progress case final progress?)
          rankLabel(
            brand.ranks,
            progress.bestRank,
            perfect: progress.perfectCleared,
          ),
        if (!tile.unlocked) hint,
      ].join(', '),
      excludeSemantics: true,
      child: GestureDetector(
        onTapDown: (_) => _press(),
        onTapCancel: () => _setPressed(false),
        onTapUp: (_) => _setPressed(false),
        onTap: _activate,
        child: AnimatedBuilder(
          animation: _shake,
          builder: (context, child) => Transform.translate(
            offset: Offset(
              math.sin(_shake.value * math.pi * 6) * 10 * (1 - _shake.value),
              0,
            ),
            child: child,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Transform.rotate(
                angle: widget.tilt,
                child: Padding(
                  padding: EdgeInsets.only(top: sink, bottom: _depth - sink),
                  child: SizedBox.square(
                    dimension: side,
                    child: Stack(
                      clipBehavior: Clip.none,
                      children: [
                        Positioned.fill(
                          child: LevelTileArt(
                            number: entry.number,
                            mode: mode,
                            depth: _depth - sink,
                          ),
                        ),
                        Positioned(
                          left: -12,
                          top: -12,
                          child: LevelNumberBadge(number: entry.number),
                        ),
                        if (tile.modeState(GameMode.hard).progress
                            case final hard? when hard.cleared && tile.unlocked)
                          Positioned(
                            right: -12,
                            top: -12,
                            child: _HardClearBadge(
                              color: rankColor(
                                RhythmPalette.of(context),
                                hard.bestRank,
                                perfect: hard.perfectCleared,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              LevelPlaque(
                title: entry.displayName(brand.menu),
                rank: switch (tile.progress) {
                  final progress? when tile.unlocked => (
                    rankLabel(
                      brand.ranks,
                      progress.bestRank,
                      perfect: progress.perfectCleared,
                    ),
                    rankColor(
                      RhythmPalette.of(context),
                      progress.bestRank,
                      perfect: progress.perfectCleared,
                    ),
                  ),
                  _ => null,
                },
                subtitle: tile.unlocked
                    ? (tile.progress == null
                          ? brand.menu.notPlayed
                          : '${brand.menu.best} ${tile.progress!.bestScore}')
                    : hint,
                locked: !tile.unlocked,
                width: side + 20,
              ),
            ],
          ),
        ),
      ),
    );
  }

  static String _lockHint(AppBrand brand, LevelTileState tile) {
    final required = tile.requiredLevel;
    return required == null
        ? ''
        : brand.menu.perfectToUnlock(required.displayName(brand.menu));
  }
}

/// Round sticker in the tile's corner, tinted with the best Hard rank.
final class _HardClearBadge extends StatelessWidget {
  const _HardClearBadge({required this.color});

  final Color color;

  @override
  Widget build(BuildContext context) {
    final palette = RhythmPalette.of(context);
    return Container(
      width: 44,
      height: 44,
      alignment: Alignment.center,
      decoration: ShapeDecoration(
        color: color,
        shape: CircleBorder(side: BorderSide(color: palette.ink, width: 3.5)),
      ),
      child: Icon(GameMode.hard.icon, size: 28, color: palette.surface),
    );
  }
}
