import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../core/audio/ui_audio.dart';
import '../../../../core/branding/app_brand.dart';
import '../../../../core/ui/theme/rhythm_theme.dart';
import '../../../../core/ui/widgets/chunky_button.dart';
import '../../../../core/ui/widgets/ribbon_banner.dart';
import '../../../../core/ui/widgets/screen_frame.dart';
import '../../../levels/domain/game_mode.dart';
import '../../../levels/presentation/level_names.dart';
import '../../../levels/presentation/mode_presentation.dart';
import '../../../progress/presentation/rank_presentation.dart';
import '../level_select_view_model.dart';

/// Pops the mode picker over the level list. Completes with the chosen mode,
/// or null when the player backs out.
///
/// The dialog may sit on a navigator above the app's scopes, so the brand
/// and UI audio of the calling screen are carried into it.
Future<GameMode?> showModePicker(BuildContext context, LevelTileState tile) {
  final brand = AppBrand.of(context);
  final audio = UiAudioScope.of(context);
  return showGeneralDialog<GameMode>(
    context: context,
    barrierDismissible: true,
    barrierLabel: brand.menu.back,
    barrierColor: RhythmPalette.of(context).scrim,
    transitionDuration: const Duration(milliseconds: 320),
    pageBuilder: (context, _, _) => BrandScope(
      brand: brand,
      child: UiAudioScope(
        audio: audio,
        child: ModePicker(tile: tile),
      ),
    ),
    transitionBuilder: (context, animation, _, child) => ScaleTransition(
      scale: CurvedAnimation(parent: animation, curve: Curves.easeOutBack),
      child: FadeTransition(opacity: animation, child: child),
    ),
  );
}

/// A card under the level's ribbon with one sticker per mode. Locked modes
/// shake and name what opens them.
final class ModePicker extends StatelessWidget {
  const ModePicker({super.key, required this.tile});

  final LevelTileState tile;

  @override
  Widget build(BuildContext context) {
    final brand = AppBrand.of(context);
    final palette = RhythmPalette.of(context);
    return ScreenFrame(
      child: Center(
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Material(
            type: MaterialType.transparency,
            child: Stack(
              clipBehavior: Clip.none,
              alignment: Alignment.topCenter,
              children: [
                Container(
                  margin: const EdgeInsets.only(top: 30),
                  padding: const EdgeInsets.fromLTRB(26, 52, 26, 24),
                  decoration: ShapeDecoration(
                    color: palette.surface,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(28),
                      side: BorderSide(color: palette.ink, width: 3.5),
                    ),
                    shadows: [
                      BoxShadow(color: palette.ink, offset: const Offset(0, 6)),
                    ],
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      for (final (index, slot) in tile.modes.indexed) ...[
                        if (index > 0) const SizedBox(width: 20),
                        ModeOption(
                          slot: slot,
                          tilt: index.isEven ? -0.025 : 0.025,
                          onSelect: () => Navigator.of(context).pop(slot.mode),
                        ),
                      ],
                    ],
                  ),
                ),
                RibbonBanner(
                  label: tile.entry.displayName(brand.menu),
                  fontSize: 30,
                ),
                Positioned(
                  right: -14,
                  top: 16,
                  child: ChunkyButton.icon(
                    label: brand.menu.back,
                    icon: Icons.close_rounded,
                    fontSize: 22,
                    sound: UiSound.back,
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// One mode sticker: name, summary, and best result or lock hint.
final class ModeOption extends StatefulWidget {
  const ModeOption({
    super.key,
    required this.slot,
    required this.tilt,
    required this.onSelect,
  });

  static const width = 230.0;

  final ModeSlotState slot;
  final double tilt;
  final VoidCallback onSelect;

  @override
  State<ModeOption> createState() => _ModeOptionState();
}

class _ModeOptionState extends State<ModeOption>
    with SingleTickerProviderStateMixin {
  static const _depth = 6.0;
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

  void _press() {
    _setPressed(true);
    UiAudioScope.of(context)
        .play(widget.slot.open ? UiSound.levelStart : UiSound.denied);
  }

  void _activate() {
    if (widget.slot.open) {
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
    final palette = RhythmPalette.of(context);
    final slot = widget.slot;
    final mode = slot.mode;
    final sink = _pressed ? _depth : 0.0;
    final status = _status(brand, palette);

    return Semantics(
      button: true,
      enabled: slot.open,
      label: [mode.label(brand.menu), status.$1].join(', '),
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
          child: Transform.rotate(
            angle: widget.tilt,
            child: Padding(
              padding: EdgeInsets.only(top: sink, bottom: _depth - sink),
              child: Container(
                width: ModeOption.width,
                padding: const EdgeInsets.fromLTRB(18, 16, 18, 16),
                decoration: ShapeDecoration(
                  color: slot.open ? mode.tint(palette) : palette.locked,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(22),
                    side: BorderSide(color: palette.ink, width: 3),
                  ),
                  shadows: [
                    BoxShadow(
                      color: palette.ink,
                      offset: Offset(0, _depth - sink),
                    ),
                  ],
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      slot.open ? mode.icon : Icons.lock_rounded,
                      size: 40,
                      color: palette.ink,
                    ),
                    const SizedBox(height: 6),
                    Text(
                      mode.label(brand.menu),
                      style: RhythmType.display(34, color: palette.ink),
                    ),
                    const SizedBox(height: 6),
                    SizedBox(
                      height: 36,
                      child: Center(
                        child: Text(
                          mode.summary(brand.menu),
                          maxLines: 2,
                          textAlign: TextAlign.center,
                          style: RhythmType.body(
                            14,
                            color: palette.inkSoft,
                            weight: 600,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                    Text.rich(
                      TextSpan(
                        children: [
                          if (status.$2 case (final rank, final color))
                            TextSpan(
                              text: '$rank  ',
                              style: RhythmType.display(18, color: color),
                            ),
                          TextSpan(text: status.$1),
                        ],
                      ),
                      maxLines: 1,
                      style: RhythmType.display(
                        16,
                        color: palette.ink,
                        weight: 600,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  /// Best result line, or the lock hint, with the best rank when there is one.
  (String, (String, Color)?) _status(AppBrand brand, RhythmPalette palette) {
    final slot = widget.slot;
    if (!slot.open) return (brand.menu.hardLocked, null);
    final progress = slot.progress;
    if (progress == null) return (brand.menu.notPlayed, null);
    final perfect = progress.perfectCleared;
    return (
      '${brand.menu.best} ${progress.bestScore}',
      (
        rankLabel(brand.ranks, progress.bestRank, perfect: perfect),
        rankColor(palette, progress.bestRank, perfect: perfect),
      ),
    );
  }
}
