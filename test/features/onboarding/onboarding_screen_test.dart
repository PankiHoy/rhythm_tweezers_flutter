import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rhythm_tweezers/src/core/audio/ui_audio.dart';
import 'package:rhythm_tweezers/src/core/branding/app_brand.dart';
import 'package:rhythm_tweezers/src/core/branding/default_brand.dart';
import 'package:rhythm_tweezers/src/core/ui/theme/rhythm_theme.dart';
import 'package:rhythm_tweezers/src/core/ui/widgets/scenery.dart';
import 'package:rhythm_tweezers/src/features/onboarding/presentation/onboarding_screen.dart';
import 'package:rhythm_tweezers/src/features/onboarding/presentation/widgets/stage_preview.dart';
import 'package:rhythm_tweezers/src/infrastructure/skins/placeholder_skin.dart';

final class _RecordingUiAudio implements UiAudio {
  final steps = <int>[];
  var musicResumes = 0;

  @override
  Future<void> preload() async {}

  final played = <UiSound>[];

  @override
  void play(UiSound sound) => played.add(sound);

  @override
  void playStep(int step) => steps.add(step);

  @override
  void resumeMenuMusic() => musicResumes++;

  @override
  void suspendMenuMusic() {}
}

final _copy = defaultBrand.onboarding;

void main() {
  late _RecordingUiAudio uiAudio;
  late int finished;
  late int skipped;

  Future<void> pumpScreen(
    WidgetTester tester, {
    bool skipLeadsToLevels = false,
  }) async {
    await tester.binding.setSurfaceSize(const Size(844, 390));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      MaterialApp(
        theme: buildRhythmTheme(),
        home: BrandScope(
          brand: defaultBrand,
          child: UiAudioScope(
            audio: uiAudio,
            child: OnboardingScreen(
              sprites: placeholderSkin.stage,
              skipLeadsToLevels: skipLeadsToLevels,
              onFinished: () => finished++,
              onSkipped: () => skipped++,
            ),
          ),
        ),
      ),
    );
  }

  /// Past the page turn; the previews keep animating, so no settle.
  Future<void> turnPage(WidgetTester tester) async {
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
  }

  setUp(() {
    uiAudio = _RecordingUiAudio();
    finished = 0;
    skipped = 0;
  });

  testWidgets('pages through every card to the level list', (tester) async {
    await pumpScreen(tester);
    expect(uiAudio.musicResumes, 1);

    for (final (title, preview) in [
      (_copy.welcomeTitle, null),
      (_copy.shortTitle, StagePreviewKind.shortHairs),
      (_copy.curlyTitle, StagePreviewKind.curlyHairs),
      (_copy.normalTitle, StagePreviewKind.normal),
      (_copy.hardTitle, StagePreviewKind.hard),
      (_copy.rememberTitle, StagePreviewKind.remember),
    ]) {
      expect(find.text(title), findsWidgets);
      if (preview != null) {
        expect(
          find.byWidgetPredicate(
            (widget) => widget is StagePreview && widget.kind == preview,
          ),
          findsOneWidget,
        );
      }
      await tester.tap(find.text(_copy.next));
      await turnPage(tester);
      expect(find.text(title), findsNothing, reason: 'the page turned');
    }

    expect(find.text(_copy.readyTitle), findsWidgets);
    expect(find.text(_copy.skip), findsNothing);
    // Every Next climbs one rung; nothing else sounds on the way.
    expect(uiAudio.steps, [0, 1, 2, 3, 4, 5]);
    expect(uiAudio.played, isEmpty);
    await tester.tap(find.text(_copy.letsGo));
    expect(uiAudio.played, [UiSound.levelStart]);
    expect(uiAudio.steps, hasLength(6));
    await tester.pump();
    expect(finished, 0, reason: 'it fades into the level list backdrop');
    await tester.pump(const Duration(milliseconds: 400));
    expect(finished, 1);
    expect(find.byType(StripeBackdrop), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('skipping back to the menu leaves at once', (tester) async {
    await pumpScreen(tester);

    await tester.tap(find.text(_copy.skip));
    await tester.pump();
    expect(skipped, 1);
    expect(finished, 0);
  });

  testWidgets('skipping on the way to the levels fades into them first', (
    tester,
  ) async {
    await pumpScreen(tester, skipLeadsToLevels: true);

    await tester.tap(find.text(_copy.skip));
    await tester.pump();
    expect(skipped, 0);
    await tester.pump(const Duration(milliseconds: 400));
    expect(skipped, 1);
  });

  testWidgets('leaving twice reports once', (tester) async {
    await pumpScreen(tester, skipLeadsToLevels: true);

    await tester.tap(find.text(_copy.skip));
    await tester.pump();
    await tester.tap(find.text(_copy.skip), warnIfMissed: false);
    await tester.pump(const Duration(milliseconds: 400));
    expect(skipped, 1);
  });

  test('no two preview hairs share a spot on the beard', () {
    for (final kind in StagePreviewKind.values) {
      final chart = StagePreview.chartFor(kind);
      final section = chart.sections.single;
      final spots = [
        for (final cue in section.hairs) section.visualProgressForCue(cue),
      ];

      expect(spots.toSet(), hasLength(spots.length), reason: '$kind');
      expect(spots.every((spot) => spot >= 0 && spot <= 1), isTrue);
    }
  });
}
