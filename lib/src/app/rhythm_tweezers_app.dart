import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../core/audio/ui_audio.dart';
import '../core/branding/app_brand.dart';
import '../core/ui/theme/rhythm_theme.dart';
import '../features/gameplay/presentation/rendering/garden_assets.dart';
import '../features/gameplay/presentation/widgets/stage_art_scope.dart';

final class RhythmTweezersApp extends StatelessWidget {
  const RhythmTweezersApp({
    super.key,
    required this.router,
    required this.brand,
    this.uiAudio = const SilentUiAudio(),
    this.stageArt,
  });

  final GoRouter router;
  final AppBrand brand;
  final UiAudio uiAudio;
  final ValueListenable<StageArt?>? stageArt;

  static final _theme = buildRhythmTheme();

  /// Used when no art is bound (tests, previews); menus draw fallbacks.
  static final ValueListenable<StageArt?> _noArt = ValueNotifier(null);

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      title: brand.displayName,
      debugShowCheckedModeBanner: false,
      theme: _theme,
      routerConfig: router,
      builder: (context, child) => BrandScope(
        brand: brand,
        child: UiAudioScope(
          audio: uiAudio,
          child: StageArtScope(
            art: stageArt ?? _noArt,
            child: child ?? const SizedBox.shrink(),
          ),
        ),
      ),
    );
  }
}
