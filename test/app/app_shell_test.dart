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
  var musicResumes = 0;

  @override
  Future<void> preload() async {}

  @override
  void play(UiSound sound) => played.add(sound);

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
    final selected = <LevelId>[];

    await tester.pumpWidget(
      _harness(
        LevelSelectScreen(
          createViewModel: () =>
              LevelSelectViewModel(catalog: _catalog, progress: progress),
          onSelect: selected.add,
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
    expect(selected, [_level1]);

    progress.value = progress.value.withResult(
      _level1,
      LevelResult(score: 100, isPerfect: true),
    );
    await tester.pump();

    expect(find.text('Get a Perfect on Level 1'), findsNothing);
    expect(find.bySemanticsLabel('Level 1, Perfect!'), findsOneWidget);
    expect(
      find.textContaining('Perfect!  Best 100', findRichText: true),
      findsOneWidget,
    );
    await tester.tap(find.text('Level 2'));
    expect(selected, [_level1, _level2]);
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
          onSelect: (_) {},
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
      createGameplayViewModel: (_) => throw StateError('must not open'),
      stageSprites: placeholderSkin.stage,
      isLevelPlayable: (id) =>
          _catalog.entryFor(id)?.isUnlocked(progress.value) ?? false,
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
