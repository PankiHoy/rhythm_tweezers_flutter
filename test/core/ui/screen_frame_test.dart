import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rhythm_tweezers/src/core/audio/ui_audio.dart';
import 'package:rhythm_tweezers/src/core/branding/app_brand.dart';
import 'package:rhythm_tweezers/src/core/branding/default_brand.dart';
import 'package:rhythm_tweezers/src/core/ui/theme/rhythm_theme.dart';
import 'package:rhythm_tweezers/src/core/ui/widgets/chunky_button.dart';
import 'package:rhythm_tweezers/src/core/ui/widgets/screen_frame.dart';
import 'package:rhythm_tweezers/src/features/gameplay/presentation/widgets/pause_menu.dart';
import 'package:rhythm_tweezers/src/features/level_select/presentation/level_select_screen.dart';
import 'package:rhythm_tweezers/src/features/level_select/presentation/level_select_view_model.dart';
import 'package:rhythm_tweezers/src/features/levels/domain/level_catalog.dart';
import 'package:rhythm_tweezers/src/features/levels/domain/level_id.dart';
import 'package:rhythm_tweezers/src/features/menu/presentation/main_menu_screen.dart';
import 'package:rhythm_tweezers/src/features/onboarding/presentation/onboarding_screen.dart';
import 'package:rhythm_tweezers/src/features/progress/domain/level_progress.dart';
import 'package:rhythm_tweezers/src/infrastructure/skins/placeholder_skin.dart';

/// An iPhone in landscape: notch insets on both sides, the home bar below.
const _phone = Size(844, 390);
const _safe = EdgeInsets.fromLTRB(59, 0, 59, 21);

final _menu = defaultBrand.menu;

void main() {
  Future<void> pump(WidgetTester tester, Widget screen) async {
    await tester.binding.setSurfaceSize(_phone);
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      MaterialApp(
        theme: buildRhythmTheme(),
        home: MediaQuery(
          data: const MediaQueryData(size: _phone, padding: _safe),
          child: BrandScope(
            brand: defaultBrand,
            child: UiAudioScope(audio: const SilentUiAudio(), child: screen),
          ),
        ),
      ),
    );
    await tester.pump(const Duration(seconds: 1));
  }

  Rect buttonRect(WidgetTester tester, String label) =>
      tester.getRect(find.widgetWithText(ChunkyButton, label));

  Rect iconButtonRect(WidgetTester tester, String label) => tester.getRect(
    find.byWidgetPredicate((w) => w is ChunkyButton && w.label == label),
  );

  testWidgets('each side keeps the larger of the safe inset and the margin', (
    tester,
  ) async {
    late EdgeInsets resolved;
    await pump(
      tester,
      Builder(
        builder: (context) {
          resolved = ScreenFrame.insetsOf(context);
          return const SizedBox();
        },
      ),
    );
    expect(resolved, EdgeInsets.fromLTRB(59, ScreenFrame.margin.top, 59, 21));
  });

  testWidgets('corner controls sit at the same spot on every screen', (
    tester,
  ) async {
    final frame = EdgeInsets.fromLTRB(59, ScreenFrame.margin.top, 59, 21);
    final topRight = Offset(_phone.width - frame.right, frame.top);

    await pump(tester, MainMenuScreen(onPlay: () {}, onHowToPlay: () {}));
    final howToPlay = buttonRect(tester, _menu.howToPlay);

    await pump(
      tester,
      OnboardingScreen(
        sprites: placeholderSkin.stage,
        skipLeadsToLevels: false,
        onFinished: () {},
        onSkipped: () {},
      ),
    );
    final skip = buttonRect(tester, defaultBrand.onboarding.skip);

    await pump(tester, PauseButton(onPause: () {}));
    final pause = iconButtonRect(tester, _menu.paused);

    final level = LevelId('bundled:level-1');
    await pump(
      tester,
      LevelSelectScreen(
        createViewModel: () => LevelSelectViewModel(
          catalog: LevelCatalog([
            LevelEntry(id: level, number: 1, title: 'Level 1'),
          ]),
          progress: ValueNotifier(ProgressSnapshot.empty),
        ),
        onSelect: (_, _) {},
        onBack: () {},
      ),
    );
    final back = iconButtonRect(tester, _menu.back);

    for (final rect in [howToPlay, skip, pause]) {
      expect(rect.topRight, topRight);
    }
    expect(back.topLeft, Offset(frame.left, frame.top));
    // The two compact corner pills are one size.
    expect(skip.height, howToPlay.height);
  });
}
