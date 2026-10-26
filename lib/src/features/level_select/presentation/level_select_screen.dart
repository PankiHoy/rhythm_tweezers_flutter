import 'dart:async';

import 'package:flutter/material.dart';

import '../../../core/audio/ui_audio.dart';
import '../../../core/branding/app_brand.dart';
import '../../../core/ui/theme/rhythm_theme.dart';
import '../../../core/ui/widgets/chunky_button.dart';
import '../../../core/ui/widgets/ribbon_banner.dart';
import '../../../core/ui/widgets/scenery.dart';
import '../../levels/domain/game_mode.dart';
import '../../levels/domain/level_id.dart';
import 'level_select_view_model.dart';
import 'widgets/coming_soon_tile.dart';
import 'widgets/level_tile.dart';
import 'widgets/mode_picker.dart';

typedef LevelSelectViewModelFactory = LevelSelectViewModel Function();

/// Game-select screen: striped backdrop, ribbon header, and one illustrated
/// sticker tile per level with its best rank as a medal. Choosing a level
/// pops the mode picker.
final class LevelSelectScreen extends StatefulWidget {
  const LevelSelectScreen({
    super.key,
    required this.createViewModel,
    required this.onSelect,
    required this.onBack,
  });

  final LevelSelectViewModelFactory createViewModel;
  final void Function(LevelId id, GameMode mode) onSelect;
  final VoidCallback onBack;

  @override
  State<LevelSelectScreen> createState() => _LevelSelectScreenState();
}

class _LevelSelectScreenState extends State<LevelSelectScreen> {
  static const _sideMargin = 24.0;

  late final LevelSelectViewModel _viewModel = widget.createViewModel();

  var _musicRequested = false;

  /// Requested once per mount. Later dependency changes (e.g. a rotation
  /// while a level covers this screen) must not restart the menu loop.
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_musicRequested) return;
    _musicRequested = true;
    UiAudioScope.of(context).resumeMenuMusic();
  }

  @override
  void dispose() {
    _viewModel.dispose();
    super.dispose();
  }

  Future<void> _pickMode(LevelTileState tile) async {
    final mode = await showModePicker(context, tile);
    if (mode != null && mounted) widget.onSelect(tile.entry.id, mode);
  }

  @override
  Widget build(BuildContext context) {
    final palette = RhythmPalette.of(context);
    final brand = AppBrand.of(context);
    // The tile row scrolls edge to edge, under the notch and home bar; only
    // its resting position and the header keep clear of them.
    final insets = MediaQuery.paddingOf(context);
    final rowStart = insets.left + _sideMargin;
    final rowEnd = insets.right + _sideMargin;
    return Scaffold(
      backgroundColor: palette.stripeLight,
      body: Stack(
        fit: StackFit.expand,
        children: [
          const StripeBackdrop(),
          SafeArea(
            left: false,
            right: false,
            minimum: const EdgeInsets.only(top: 14, bottom: 12),
            child: Column(
              children: [
                Padding(
                  padding: EdgeInsets.only(left: rowStart, right: rowEnd),
                  child: Row(
                    children: [
                      ChunkyButton.icon(
                        label: brand.menu.back,
                        icon: Icons.arrow_back_rounded,
                        sound: UiSound.back,
                        onPressed: widget.onBack,
                      ),
                      Expanded(
                        child: Center(
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            child: RibbonBanner(label: brand.menu.chooseLevel),
                          ),
                        ),
                      ),
                      // Balances the back button so the ribbon stays centred.
                      const SizedBox(width: 56),
                    ],
                  ),
                ),
                Expanded(
                  child: ValueListenableBuilder<List<LevelTileState>>(
                    valueListenable: _viewModel.tiles,
                    builder: (context, tiles, _) => LayoutBuilder(
                      builder: (context, constraints) {
                        // Whatever height is left after the badge room
                        // (2 × 28), the plaque, and the sink depth.
                        final tileSide = (constraints.maxHeight - 150).clamp(
                          90.0,
                          190.0,
                        );
                        // The viewport always spans the screen; a short
                        // row is centred inside it.
                        return Align(
                          child: SingleChildScrollView(
                            scrollDirection: Axis.horizontal,
                            // Room for the corner badges and tilt, which
                            // overhang each tile, and the safe-area insets at
                            // either end of the row.
                            padding: EdgeInsets.fromLTRB(
                              rowStart,
                              28,
                              rowEnd,
                              28,
                            ),
                            child: ConstrainedBox(
                              constraints: BoxConstraints(
                                minWidth:
                                    constraints.maxWidth - rowStart - rowEnd,
                              ),
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  for (
                                    var index = 0;
                                    index < tiles.length;
                                    index++
                                  )
                                    Padding(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 22,
                                      ),
                                      child: LevelTile(
                                        key: ValueKey(tiles[index].entry.id),
                                        tile: tiles[index],
                                        side: tileSide,
                                        tilt: index.isEven ? -0.035 : 0.03,
                                        onSelect: () =>
                                            unawaited(_pickMode(tiles[index])),
                                      ),
                                    ),
                                  Padding(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 22,
                                    ),
                                    child: ComingSoonTile(
                                      number: tiles.length + 1,
                                      side: tileSide,
                                      tilt: tiles.length.isEven ? -0.035 : 0.03,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
