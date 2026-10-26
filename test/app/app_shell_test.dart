import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rhythm_tweezers/src/app/navigation/app_router.dart';
import 'package:rhythm_tweezers/src/app/rhythm_tweezers_app.dart';
import 'package:rhythm_tweezers/src/core/audio/ui_audio.dart';
import 'package:rhythm_tweezers/src/core/branding/app_brand.dart';
import 'package:rhythm_tweezers/src/core/branding/default_brand.dart';
import 'package:rhythm_tweezers/src/core/ui/theme/rhythm_theme.dart';
import 'package:rhythm_tweezers/src/core/ui/widgets/chunky_button.dart';
import 'package:rhythm_tweezers/src/features/gameplay/domain/game_session.dart';
import 'package:rhythm_tweezers/src/features/gameplay/domain/performance_review.dart';
import 'package:rhythm_tweezers/src/features/gameplay/presentation/widgets/cleared_celebration.dart';
import 'package:rhythm_tweezers/src/features/gameplay/presentation/widgets/results_view.dart';
import 'package:rhythm_tweezers/src/features/level_select/presentation/level_select_screen.dart';
import 'package:rhythm_tweezers/src/features/level_select/presentation/level_select_view_model.dart';
import 'package:rhythm_tweezers/src/features/level_select/presentation/widgets/level_tile.dart';
import 'package:rhythm_tweezers/src/features/level_select/presentation/widgets/mode_picker.dart';
import 'package:rhythm_tweezers/src/features/levels/domain/game_mode.dart';
import 'package:rhythm_tweezers/src/features/levels/domain/level_catalog.dart';
import 'package:rhythm_tweezers/src/features/levels/domain/level_id.dart';
import 'package:rhythm_tweezers/src/features/levels/domain/rhythm_chart.dart';
import 'package:rhythm_tweezers/src/features/progress/application/level_progress_store.dart';
import 'package:rhythm_tweezers/src/features/progress/domain/level_progress.dart';
import 'package:rhythm_tweezers/src/features/progress/domain/level_result.dart';
import 'package:rhythm_tweezers/src/features/startup/application/app_startup.dart';
import 'package:rhythm_tweezers/src/features/startup/presentation/splash_screen.dart';
import 'package:rhythm_tweezers/src/infrastructure/skins/placeholder_skin.dart';

final _level1 = LevelId('bundled:level-1');
final _level2 = LevelId('bundled:level-2');

final _catalog = LevelCatalog([
  LevelEntry(id: _level1, number: 1, title: 'Level 1'),
  LevelEntry(
    id: _level2,
    number: 2,
    title: 'Level 2',
    unlock: PerfectClearRequirement(_level1),
  ),
]);

Widget _harness(Widget child, {UiAudio audio = const SilentUiAudio()}) =>
    MaterialApp(
      theme: buildRhythmTheme(),
      home: BrandScope(
        brand: defaultBrand,
        child: UiAudioScope(audio: audio, child: child),
      ),
    );

final class _RecordingUiAudio implements UiAudio {
  final played = <UiSound>[];
  final steps = <int>[];
  var musicResumes = 0;

  @override
  Future<void> preload() async {}

  @override
  void play(UiSound sound) => played.add(sound);

  @override
  void playStep(int step) => steps.add(step);

  @override
  void resumeMenuMusic() => musicResumes++;

  @override
  void suspendMenuMusic() {}
}

void main() {
  setUp(() {
    TestWidgetsFlutterBinding.ensureInitialized();
  });

  testWidgets('splash waits for both warm-up and its minimum duration', (
    tester,
  ) async {
    final warmUp = Completer<void>();
    final delay = Completer<void>();
    var finished = 0;
    await tester.pumpWidget(
      _harness(
        SplashScreen(
          startup: AppStartup(
            warmUp: () => warmUp.future,
            delay: (_) => delay.future,
          ),
          onFinished: () => finished++,
        ),
      ),
    );

    warmUp.complete();
    await tester.pump();
    expect(finished, 0);

    delay.complete();
    await tester.pump();
    expect(finished, 1);
    await tester.pump(const Duration(seconds: 2));
  });

  testWidgets('level 2 stays locked until level 1 is perfected', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(844, 390));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final progress = ValueNotifier(ProgressSnapshot.empty);
    final selected = <(LevelId, GameMode)>[];

    await tester.pumpWidget(
      _harness(
        LevelSelectScreen(
          createViewModel: () =>
              LevelSelectViewModel(catalog: _catalog, progress: progress),
          onSelect: (id, mode) => selected.add((id, mode)),
          onBack: () {},
        ),
      ),
    );

    expect(find.text('Get a Perfect on Level 1'), findsOneWidget);
    expect(find.text('Coming soon'), findsOneWidget);
    await tester.tap(find.text('?').last, warnIfMissed: false);
    await tester.pump(const Duration(milliseconds: 600));
    expect(selected, isEmpty);

    await tester.tap(find.text('Level 2'));
    await tester.pump(const Duration(milliseconds: 500));
    expect(selected, isEmpty);

    await tester.tap(find.text('Level 1'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Normal'));
    await tester.pumpAndSettle();
    expect(selected, [(_level1, GameMode.normal)]);

    progress.value = progress.value.withResult(
      _level1,
      LevelResult(score: 100, isPerfect: true),
      mode: GameMode.normal,
    );
    await tester.pump();

    expect(find.text('Get a Perfect on Level 1'), findsNothing);
    expect(find.bySemanticsLabel('Level 1, Perfect!'), findsOneWidget);
    expect(
      find.textContaining('Perfect!  Best 100', findRichText: true),
      findsOneWidget,
    );
    await tester.tap(find.text('Level 2'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Normal'));
    await tester.pumpAndSettle();
    expect(selected, [(_level1, GameMode.normal), (_level2, GameMode.normal)]);
  });

  testWidgets('Hard stays locked in the picker until Normal is perfected', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(844, 390));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final progress = ValueNotifier(ProgressSnapshot.empty);
    final selected = <(LevelId, GameMode)>[];
    final audio = _RecordingUiAudio();

    await tester.pumpWidget(
      _harness(
        audio: audio,
        LevelSelectScreen(
          createViewModel: () =>
              LevelSelectViewModel(catalog: _catalog, progress: progress),
          onSelect: (id, mode) => selected.add((id, mode)),
          onBack: () {},
        ),
      ),
    );

    await tester.tap(find.text('Level 1'));
    await tester.pumpAndSettle();
    expect(audio.played, [UiSound.levelPick]);
    expect(find.text('Get a Perfect on Normal'), findsOneWidget);
    await tester.tap(find.text('Hard'));
    await tester.pumpAndSettle();
    expect(selected, isEmpty);
    expect(audio.played.last, UiSound.denied);

    // Backing out closes the picker without choosing.
    await tester.tap(find.byIcon(Icons.close_rounded));
    await tester.pumpAndSettle();
    expect(find.text('Hard'), findsNothing);

    progress.value = progress.value.withResult(
      _level1,
      LevelResult(score: 100, isPerfect: true),
      mode: GameMode.normal,
    );
    await tester.pump();
    await tester.tap(find.text('Level 1'));
    await tester.pumpAndSettle();
    expect(find.text('Get a Perfect on Normal'), findsNothing);
    expect(
      find.descendant(
        of: find.byType(ModePicker),
        matching: find.text('Not played yet'),
      ),
      findsOneWidget,
      reason: 'Hard is open but unplayed; Normal shows its best',
    );
    await tester.tap(find.text('Hard'));
    await tester.pumpAndSettle();
    expect(selected, [(_level1, GameMode.hard)]);
    expect(audio.played.last, UiSound.levelStart);
  });

  testWidgets('a Hard clear shows its badge on the tile', (tester) async {
    await tester.binding.setSurfaceSize(const Size(844, 390));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final progress = ValueNotifier(
      ProgressSnapshot.empty.withResult(
        _level1,
        LevelResult(score: 85, isPerfect: false),
        mode: GameMode.hard,
      ),
    );

    await tester.pumpWidget(
      _harness(
        LevelSelectScreen(
          createViewModel: () =>
              LevelSelectViewModel(catalog: _catalog, progress: progress),
          onSelect: (_, _) {},
          onBack: () {},
        ),
      ),
    );

    expect(find.byIcon(Icons.bolt_rounded), findsOneWidget);
    expect(
      find.text('Not played yet'),
      findsOneWidget,
      reason: 'the plaque keeps showing Normal',
    );
  });

  test('play routes carry the mode only when it is not Normal', () {
    expect(AppRoutes.play(_level1), '/play/bundled%3Alevel-1');
    expect(
      AppRoutes.play(_level1, mode: GameMode.hard),
      '/play/bundled%3Alevel-1?mode=hard',
    );
    expect(GameMode.parse('hard'), GameMode.hard);
    expect(GameMode.parse('nonsense'), GameMode.normal);
    expect(GameMode.parse(null), GameMode.normal);
  });

  testWidgets('buttons sound on press, before the finger lifts', (
    tester,
  ) async {
    final audio = _RecordingUiAudio();
    var pressed = 0;
    await tester.pumpWidget(
      _harness(
        audio: audio,
        Center(
          child: ChunkyButton(label: 'Go', onPressed: () => pressed++),
        ),
      ),
    );

    final gesture = await tester.startGesture(
      tester.getCenter(find.byType(ChunkyButton)),
    );
    await tester.pump();
    expect(audio.played, [UiSound.tap]);
    expect(pressed, 0);

    await gesture.up();
    await tester.pump();
    expect(pressed, 1);
    expect(audio.played, [UiSound.tap], reason: 'one sound per tap');
  });

  testWidgets('the level row scrolls under the notch but rests clear of it', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(844, 390));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    const notch = 47.0;

    await tester.pumpWidget(
      MaterialApp(
        theme: buildRhythmTheme(),
        home: MediaQuery(
          data: const MediaQueryData(
            size: Size(844, 390),
            padding: EdgeInsets.only(left: notch, right: notch, bottom: 21),
          ),
          child: BrandScope(
            brand: defaultBrand,
            child: UiAudioScope(
              audio: const SilentUiAudio(),
              child: LevelSelectScreen(
                createViewModel: () => LevelSelectViewModel(
                  catalog: _catalog,
                  progress: ValueNotifier(ProgressSnapshot.empty),
                ),
                onSelect: (_, _) {},
                onBack: () {},
              ),
            ),
          ),
        ),
      ),
    );

    final viewport = tester.getRect(find.byType(SingleChildScrollView));
    expect(viewport.left, 0, reason: 'the row reaches the screen edge');
    expect(viewport.right, 844);
    final firstTile = tester.getRect(find.byType(LevelTile).first);
    expect(firstTile.left, greaterThanOrEqualTo(notch));
    final back = tester.getRect(find.byType(ChunkyButton).first);
    expect(back.left, greaterThanOrEqualTo(notch), reason: 'header stays safe');
  });

  testWidgets('menu music is requested once, not on every rotation', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(844, 390));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final audio = _RecordingUiAudio();
    await tester.pumpWidget(
      _harness(
        audio: audio,
        LevelSelectScreen(
          createViewModel: () => LevelSelectViewModel(
            catalog: _catalog,
            progress: ValueNotifier(ProgressSnapshot.empty),
          ),
          onSelect: (_, _) {},
          onBack: () {},
        ),
      ),
    );
    await tester.binding.setSurfaceSize(const Size(390, 844));
    await tester.pump();

    expect(audio.musicResumes, 1);
  });

  testWidgets('results reveal the rank, unlock banner, and exits', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(844, 390));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final review = _perfectReview();
    final audio = _RecordingUiAudio();
    var exits = 0;
    var retries = 0;

    await tester.pumpWidget(
      _harness(
        audio: audio,
        ResultsView(
          review: review,
          recorded: RecordedResult(
            result: review.result,
            isNewBest: true,
            newlyUnlocked: [_catalog.entries.last],
          ),
          onRetry: () => retries++,
          onExit: () => exits++,
        ),
      ),
    );

    // Buttons are inert until the reveal finishes; the tap skips instead.
    await tester.tap(find.text('Levels'), warnIfMissed: false);
    expect(exits, 0);

    await tester.pumpAndSettle();
    expect(find.text('Salon Inspector'), findsOneWidget);
    expect(find.text('Perfect!'), findsWidgets);
    expect(find.text('Level 2 unlocked!'), findsOneWidget);
    // The early tap skipped the reveal, so only the stamp's jingle plays.
    expect(audio.played, [UiSound.rankPerfect]);

    await tester.tap(find.text('Levels'));
    await tester.tap(find.text('Try again'));
    expect(exits, 1);
    expect(retries, 1);
  });

  testWidgets('results announce a newly opened Hard mode', (tester) async {
    await tester.binding.setSurfaceSize(const Size(844, 390));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final review = _perfectReview();

    await tester.pumpWidget(
      _harness(
        ResultsView(
          review: review,
          recorded: RecordedResult(
            result: review.result,
            isNewBest: false,
            newlyUnlocked: const [],
            newlyOpenedModes: const [GameMode.hard],
          ),
          onRetry: () {},
          onExit: () {},
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Hard mode unlocked!'), findsOneWidget);
  });

  testWidgets('an unskipped reveal ticks once per remark, then the rank', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(844, 390));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final review = _perfectReview();
    final audio = _RecordingUiAudio();
    await tester.pumpWidget(
      _harness(
        audio: audio,
        ResultsView(
          review: review,
          recorded: null,
          onRetry: () {},
          onExit: () {},
        ),
      ),
    );

    await tester.pumpAndSettle();
    expect(audio.played, [
      for (final _ in review.remarks) UiSound.resultLine,
      UiSound.rankPerfect,
    ]);
  });

  testWidgets('the celebration headlines a perfect and keeps looping', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(844, 390));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(_harness(const ClearedCelebration(perfect: true)));

    await tester.pump(const Duration(milliseconds: 1200));
    expect(find.text('Perfect!'), findsWidgets);
    await tester.pump(const Duration(seconds: 5));
    expect(find.byType(ClearedCelebration), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('a locked level cannot be opened by deep link', (tester) async {
    await tester.binding.setSurfaceSize(const Size(844, 390));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final progress = ValueNotifier(ProgressSnapshot.empty);
    final router = AppRouter(
      startup: AppStartup(warmUp: () async {}, delay: (_) async {}),
      createLevelSelectViewModel: () =>
          LevelSelectViewModel(catalog: _catalog, progress: progress),
      createGameplayViewModel: (_, _) => throw StateError('must not open'),
      stageSprites: placeholderSkin.stage,
      isLevelPlayable: (id, _) =>
          _catalog.entryFor(id)?.isUnlocked(progress.value) ?? false,
      shouldOnboard: () => false,
      onOnboardingFinished: () {},
      initialLocation: AppRoutes.play(_level2),
    );

    await tester.pumpWidget(
      RhythmTweezersApp(router: router.router, brand: defaultBrand),
    );
    await tester.pumpAndSettle();

    expect(find.text('Choose a level'), findsWidgets);
    expect(tester.takeException(), isNull);
  });
}

PerformanceReview _perfectReview() {
  const cue = HairCue(
    id: 0,
    sectionIndex: 0,
    localIndex: 0,
    growBeat: 0,
    targetBeat: 4,
    track: 0,
  );
  final chart = RhythmChart(
    title: 'Results',
    timeline: BeatTimeline(const [TempoPoint(beat: 0, bpm: 120)]),
    sections: [
      RhythmSection(index: 0, startBeat: 0, patternLength: 4, hairs: [cue]),
    ],
    endBeat: 8,
  );
  final session = GameSession(chart)
    ..registerPress(chart.timeline.durationAtBeat(4))
    ..finish(chart.duration);
  return PerformanceReview.evaluate(chart: chart, session: session);
}
