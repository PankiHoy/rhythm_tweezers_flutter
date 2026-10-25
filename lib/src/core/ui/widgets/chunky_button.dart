import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../audio/ui_audio.dart';
import '../theme/rhythm_theme.dart';

enum ChunkyButtonTone { accent, plain }

/// Pill button with a solid lower edge that sinks when pressed.
///
/// It rebuilds only on press state changes; there is no ink animation.
final class ChunkyButton extends StatefulWidget {
  const ChunkyButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.tone = ChunkyButtonTone.plain,
    this.fontSize = 22,
    this.padding = const EdgeInsets.symmetric(horizontal: 30, vertical: 14),
    this.sound = UiSound.tap,
  }) : circular = false;

  /// Circular icon-only variant; [label] is used for semantics.
  const ChunkyButton.icon({
    super.key,
    required this.label,
    required IconData this.icon,
    required this.onPressed,
    this.tone = ChunkyButtonTone.plain,
    this.fontSize = 26,
    this.sound = UiSound.tap,
  }) : padding = const EdgeInsets.all(12),
       circular = true;

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final ChunkyButtonTone tone;
  final double fontSize;
  final EdgeInsets padding;
  final bool circular;

  /// Feedback sound; null keeps the button silent (e.g. during play).
  final UiSound? sound;

  @override
  State<ChunkyButton> createState() => _ChunkyButtonState();
}

class _ChunkyButtonState extends State<ChunkyButton> {
  static const _depth = 5.0;
  var _pressed = false;

  void _setPressed(bool value) {
    if (_pressed == value) return;
    setState(() => _pressed = value);
  }

  @override
  Widget build(BuildContext context) {
    final palette = RhythmPalette.of(context);
    final enabled = widget.onPressed != null;
    final (fill, ink) = switch (widget.tone) {
      ChunkyButtonTone.accent => (palette.accent, palette.onAccent),
      ChunkyButtonTone.plain => (palette.surface, palette.ink),
    };
    final sink = _pressed ? _depth : 0.0;
    // Sticker look: every button carries a heavy ink outline.
    final outline = BorderSide(color: palette.ink, width: 3);
    final shape = widget.circular
        ? CircleBorder(side: outline)
        : StadiumBorder(side: outline);

    final content = widget.circular
        ? Icon(widget.icon, size: widget.fontSize, color: ink)
        : Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (widget.icon case final icon?) ...[
                Icon(icon, size: widget.fontSize * 1.1, color: ink),
                SizedBox(width: widget.fontSize * 0.35),
              ],
              Text(
                widget.label,
                style: RhythmType.display(widget.fontSize, color: ink),
              ),
            ],
          );

    return Semantics(
      button: true,
      enabled: enabled,
      label: widget.label,
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        // Feedback fires on press, not release, so the tap feels instant.
        onTapDown: enabled
            ? (_) {
                _setPressed(true);
                if (widget.sound case final sound?) {
                  UiAudioScope.of(context).play(sound);
                }
              }
            : null,
        onTapCancel: () => _setPressed(false),
        onTapUp: enabled ? (_) => _setPressed(false) : null,
        onTap: enabled
            ? () {
                unawaited(HapticFeedback.selectionClick());
                widget.onPressed!();
              }
            : null,
        child: Opacity(
          opacity: enabled ? 1 : 0.5,
          child: Padding(
            padding: EdgeInsets.only(top: sink, bottom: _depth - sink),
            child: DecoratedBox(
              decoration: ShapeDecoration(
                color: fill,
                shape: shape,
                shadows: [
                  BoxShadow(
                    color: palette.ink,
                    offset: Offset(0, _depth - sink),
                  ),
                ],
              ),
              child: Padding(padding: widget.padding, child: content),
            ),
          ),
        ),
      ),
    );
  }
}
