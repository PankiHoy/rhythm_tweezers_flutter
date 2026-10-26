import 'package:flutter/material.dart';

import '../../../core/branding/app_brand.dart';
import '../../../core/ui/theme/rhythm_theme.dart';
import '../domain/game_mode.dart';

/// How a [GameMode] is named, coloured, and marked across menus.
extension GameModePresentation on GameMode {
  String label(MenuCopy copy) => switch (this) {
    GameMode.normal => copy.normal,
    GameMode.hard => copy.hard,
  };

  String summary(MenuCopy copy) => switch (this) {
    GameMode.normal => copy.normalSummary,
    GameMode.hard => copy.hardSummary,
  };

  Color tint(RhythmPalette palette) => switch (this) {
    GameMode.normal => palette.modeNormal,
    GameMode.hard => palette.modeHard,
  };

  IconData get icon => switch (this) {
    GameMode.normal => Icons.music_note_rounded,
    GameMode.hard => Icons.bolt_rounded,
  };
}
