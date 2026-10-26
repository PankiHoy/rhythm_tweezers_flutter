import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rhythm_tweezers/src/features/gameplay/application/gameplay_run.dart';
import 'package:rhythm_tweezers/src/features/gameplay/domain/mode_rules.dart';
import 'package:rhythm_tweezers/src/features/gameplay/domain/remember_cover_sequence.dart';
import 'package:rhythm_tweezers/src/features/gameplay/presentation/rendering/garden_assets.dart';
import 'package:rhythm_tweezers/src/features/gameplay/presentation/rendering/garden_painter.dart';
import 'package:rhythm_tweezers/src/features/gameplay/presentation/rendering/pincer_entrance.dart';
import 'package:rhythm_tweezers/src/features/gameplay/presentation/rendering/stage_geometry.dart';
import 'package:rhythm_tweezers/src/features/gameplay/presentation/rendering/tweezers_renderer.dart';
import 'package:rhythm_tweezers/src/features/gameplay/presentation/stage/pluck_effect_event.dart';
import 'package:rhythm_tweezers/src/features/gameplay/presentation/stage/stage_scene.dart';
import 'package:rhythm_tweezers/src/features/levels/domain/rhythm_chart.dart';
import 'package:rhythm_tweezers/src/infrastructure/skins/placeholder_skin.dart';

import '../../../../support/chart_fixtures.dart';

const _stageSize = Size(874, 402);

/// Paints one frame of [scene] offscreen; any renderer error fails the test.
void _paintFrame(GardenPainter painter) {
  final recorder = ui.PictureRecorder();
  painter.paint(Canvas(recorder), _stageSize);
  recorder.endRecording().dispose();
}

void main() {
  late GardenAssets assets;

  Future<void> loadAssets(WidgetTester tester) async {
    await tester.runAsync(() async {
      assets = await GardenAssets.load(placeholderSkin.stage);
    });
    addTearDown(assets.dispose);
  }

  GardenPainter painterFor(
    StageScene scene, {
    ValueListenable<PluckEffectEvent?>? effect,
    Listenable? repaint,
  }) => GardenPainter(
    scene: scene,
    assets: assets,
    pluckEffectFrame: effect ?? ValueNotifier<PluckEffectEvent?>(null),
    repaint: repaint ?? ChangeNotifier(),
  );

  testWidgets('paints before a level is loaded', (tester) async {
    await loadAssets(tester);

    _paintFrame(painterFor(StageScene()));
  });

  testWidgets('paints every state a short hair goes through', (tester) async {
    await loadAssets(tester);
    final chart = chartWithSections([
      [0, 1, 2],
      [0],
    ]);
    final run = GameplayRun(chart, random: math.Random(1));
    final scene = StageScene()..begin(run);
    final painter = painterFor(scene);

    // Growing, then fully grown with the tweezers on their way.
    for (final beat in [0.1, 0.2, 2.5, 3.5, 4.0]) {
      scene.moveToBeat(beat);
      _paintFrame(painter);
    }

    // Perfect: plucked and falling.
    final timeline = chart.timeline;
    run.session.registerPress(timeline.durationAtBeat(4));
    scene
      ..moveToBeat(4)
      ..shortHairPlucked(chart.hairs[0]);
    // Near: snapped in half.
    final near = timeline.durationAtBeat(5) + const Duration(milliseconds: 90);
    run.session.registerPress(near);
    for (final beat in [4.05, 4.3, 5.2, 5.6]) {
      scene.moveToBeat(beat);
      _paintFrame(painter);
    }

    // Missed hair stays, the next vegetable slides in, then the last one.
    for (final beat in [7.0, 7.5, 7.99, 8.0, 15.5, 16.0]) {
      scene.moveToBeat(beat);
      _paintFrame(painter);
    }
  });

  testWidgets('paints a curly hair held, released, and broken', (tester) async {
    await loadAssets(tester);
    final chart = RhythmChart(
      title: 'Curly states',
      timeline: steadyTimeline(),
      sections: [
        RhythmSection(
          index: 0,
          startBeat: 0,
          patternLength: 4,
          hairs: [
            hairCue(id: 0, growBeat: 0, kind: HairKind.long, holdBeats: 0.5),
            hairCue(
              id: 1,
              growBeat: 1,
              localIndex: 1,
              kind: HairKind.long,
              holdBeats: 0.5,
            ),
            hairCue(
              id: 2,
              growBeat: 2,
              localIndex: 2,
              kind: HairKind.long,
              holdBeats: 0.5,
            ),
          ],
        ),
      ],
      endBeat: 8,
      tickBeats: 0.25,
    );
    final run = GameplayRun(chart, random: math.Random(1));
    final scene = StageScene()..begin(run);
    final effect = ValueNotifier<PluckEffectEvent?>(null);
    final painter = painterFor(scene, effect: effect);
    final timeline = chart.timeline;

    scene.moveToBeat(0.2);
    _paintFrame(painter);

    // Held to the release beat: perfect, with the burst frame.
    run.session.registerPress(timeline.durationAtBeat(4));
    for (final beat in [4.0, 4.25, 4.49]) {
      scene.moveToBeat(beat);
      _paintFrame(painter);
    }
    final release = timeline.durationAtBeat(4.5);
    scene
      ..moveTo(release)
      ..longHairReleased(run.session.completeHoldIfDue(release)!.cue!);
    effect.value = scene.pluckEffectEvent;
    _paintFrame(painter);
    effect.value = null;
    scene.moveToBeat(4.7);
    _paintFrame(painter);

    // Caught late: near, the outer half falls.
    final late = timeline.durationAtBeat(5) + const Duration(milliseconds: 90);
    run.session.registerPress(late);
    scene.moveTo(timeline.durationAtBeat(5.5));
    run.session.completeHoldIfDue(scene.position);
    scene.moveToBeat(5.6);
    _paintFrame(painter);

    // Let go early: a miss that keeps the full curl.
    run.session.registerPress(timeline.durationAtBeat(6));
    run.session.registerRelease(timeline.durationAtBeat(6.1));
    scene.moveToBeat(6.2);
    _paintFrame(painter);
  });

  testWidgets('paints full and one-sided remember covers', (tester) async {
    await loadAssets(tester);
    final chart = chartWithSections([
      for (var index = 0; index < 24; index++) [0, 0.5, 1, 2, 2.5, 3],
    ]);
    final run = GameplayRun(
      chart,
      random: math.Random(7),
      rules: ModeRules.hard,
    );
    final scene = StageScene()..begin(run);
    final painter = painterFor(scene);
    final modes = run.coverModes.values.toSet();
    expect(modes, contains(RememberCoverMode.full));
    expect(
      modes.intersection({RememberCoverMode.left, RememberCoverMode.right}),
      isNotEmpty,
    );

    for (final section in chart.sections) {
      for (final offset in [-0.5, 0.0, 2.0]) {
        scene.moveToBeat(section.responseStartBeat + offset);
        _paintFrame(painter);
      }
    }
  });

  testWidgets('repaints on the frame signal and on a pluck burst', (
    tester,
  ) async {
    await loadAssets(tester);
    final frames = ChangeNotifier();
    final effect = ValueNotifier<PluckEffectEvent?>(null);
    final scene = StageScene();
    final painter = painterFor(scene, effect: effect, repaint: frames);
    var repaints = 0;
    painter.addListener(() => repaints++);

    // ignore: invalid_use_of_protected_member, invalid_use_of_visible_for_testing_member
    frames.notifyListeners();
    effect.value = PluckEffectEvent(
      serial: 1,
      cue: hairCue(id: 0, growBeat: 0),
      jawBeat: 4,
      pullProgress: 0,
    );
    expect(repaints, 2);

    expect(painter.shouldRepaint(painter), isFalse);
    expect(
      painter.shouldRepaint(
        painterFor(StageScene(), effect: effect, repaint: frames),
      ),
      isTrue,
    );
  });

  testWidgets('the tweezers fly in from above before the response', (
    tester,
  ) async {
    await loadAssets(tester);
    final chart = chartWithSections([
      [0, 1, 2],
    ]);
    final section = chart.sections.single;
    final run = GameplayRun(chart, random: math.Random(1));
    final scene = StageScene()..begin(run);
    final painter = painterFor(scene);
    final geometry = StageGeometry(_stageSize);

    /// Opaque, grey pixels over the tweezers' sprite area for the pose at
    /// [poseBeat], with the scene at [beat].
    Future<int> pincerPixelsAt(double beat, {required double poseBeat}) async {
      scene.moveToBeat(beat);
      final pose = PincerEntrance.poseAt(geometry, section, poseBeat)!;
      final across = Offset(-pose.direction.dy, pose.direction.dx);
      var count = 0;
      await tester.runAsync(() async {
        final recorder = ui.PictureRecorder();
        painter.paint(Canvas(recorder), _stageSize);
        final image = await recorder.endRecording().toImage(
          _stageSize.width.round(),
          _stageSize.height.round(),
        );
        final bytes = (await image.toByteData())!;
        for (var along = 0.05; along < 0.95; along += 0.05) {
          for (var side = -0.25; side <= 0.25; side += 0.05) {
            final point =
                pose.jaw +
                pose.direction * geometry.pincerHeight * along +
                across * geometry.pincerHeight * side;
            final x = point.dx.round();
            final y = point.dy.round();
            if (x < 0 || y < 0 || x >= image.width || y >= image.height) {
              continue;
            }
            final offset = (y * image.width + x) * 4;
            final r = bytes.getUint8(offset);
            final b = bytes.getUint8(offset + 2);
            final a = bytes.getUint8(offset + 3);
            if (a > 200 && (r - b).abs() < 30) count++;
          }
        }
        image.dispose();
      });
      return count;
    }

    final midFlight = PincerEntrance.startBeatFor(section) + 1.4;
    expect(
      await pincerPixelsAt(midFlight, poseBeat: midFlight),
      greaterThan(20),
      reason: 'the grey tweezers are drawn on their flight path',
    );
    expect(
      await pincerPixelsAt(
        PincerEntrance.startBeatFor(section) - 0.2,
        poseBeat: midFlight,
      ),
      0,
      reason: 'nothing is drawn there before the flight',
    );
  });

  testWidgets('a tap jabs the tweezers in towards the vegetable', (
    tester,
  ) async {
    await loadAssets(tester);
    final chart = chartWithSections([
      [0, 1, 2],
    ]);
    final section = chart.sections.single;
    final geometry = StageGeometry(_stageSize);

    /// Grey, opaque pixels over the sprite of tweezers whose tips are at
    /// [jaw], pointing along [direction].
    Future<int> pixelsAround(
      StageScene scene,
      Offset jaw,
      Offset direction,
    ) async {
      final painter = painterFor(scene);
      final across = Offset(-direction.dy, direction.dx);
      var count = 0;
      await tester.runAsync(() async {
        final recorder = ui.PictureRecorder();
        painter.paint(Canvas(recorder), _stageSize);
        final image = await recorder.endRecording().toImage(
          _stageSize.width.round(),
          _stageSize.height.round(),
        );
        final bytes = (await image.toByteData())!;
        for (var along = 0.05; along < 0.95; along += 0.05) {
          for (var side = -0.25; side <= 0.25; side += 0.05) {
            final point =
                jaw +
                direction * geometry.pincerHeight * along +
                across * geometry.pincerHeight * side;
            final x = point.dx.round();
            final y = point.dy.round();
            if (x < 0 || y < 0 || x >= image.width || y >= image.height) {
              continue;
            }
            final offset = (y * image.width + x) * 4;
            final r = bytes.getUint8(offset);
            final b = bytes.getUint8(offset + 2);
            final a = bytes.getUint8(offset + 3);
            if (a > 200 && (r - b).abs() < 30) count++;
          }
        }
        image.dispose();
      });
      return count;
    }

    // Halfway between the first two hairs, so no hair is plucked.
    const beat = 4.5;
    final resting = StageScene()
      ..begin(GameplayRun(chart, random: math.Random(1)))
      ..moveToBeat(beat);
    final jabbing = StageScene()
      ..begin(GameplayRun(chart, random: math.Random(1)))
      ..moveToBeat(beat - 0.06)
      ..pincerSnapped()
      ..moveToBeat(beat);
    final pose = TweezersRenderer.travelPose(geometry, section, resting);
    final jabbed = pose.jaw - pose.direction * geometry.pincerLungeDistance;

    expect(jabbing.pincerClosed, isTrue);
    expect(
      await pixelsAround(jabbing, jabbed, pose.direction),
      greaterThan(await pixelsAround(resting, jabbed, pose.direction) + 10),
      reason: 'the jabbing tweezers sit closer to the vegetable',
    );
  });
}
