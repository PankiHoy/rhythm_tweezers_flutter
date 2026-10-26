import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../../core/skin/game_skin.dart';
import '../../../../core/ui/theme/rhythm_theme.dart';
import '../../../gameplay/application/gameplay_run.dart';
import '../../../gameplay/domain/mode_rules.dart';
import '../../../gameplay/domain/remember_cover_sequence.dart';
import '../../../gameplay/presentation/stage/stage_scene.dart';
import '../../../gameplay/presentation/widgets/garden_stage.dart';
import '../../../levels/domain/rhythm_chart.dart';

/// What a [StagePreview] demonstrates.
enum StagePreviewKind {
  /// Four short hairs on the beat.
  shortHairs,

  /// A curly hair between two short ones.
  curlyHairs,

  /// A busier beard, every hair in sight.
  normal,

  /// One side of the beard under a leaf.
  hard,

  /// The whole beard under the leaves.
  remember,
}

/// A looping, self-playing vegetable drawn by the real stage renderer with
/// the skin's sprites, framed as a sticker for the explainer cards.
///
/// One section grows its hairs, then the tweezers pluck every one on its
/// beat; the leaves, when shown, are the gameplay cover sprites.
final class StagePreview extends StatefulWidget {
  const StagePreview({super.key, required this.kind, required this.sprites});

  final StagePreviewKind kind;
  final StageSpriteSet sprites;

  static const _bpm = 110.0;
  static const _tailBeats = 1.0;

  @override
  State<StagePreview> createState() => _StagePreviewState();

  /// One vegetable whose hairs show what [kind] is about.
  ///
  /// A hair's place on the beard follows its beat within the pattern, and
  /// the beard ends at beat 3, so hairs stay within 0–3 and never share a
  /// spot.
  @visibleForTesting
  static RhythmChart chartFor(StagePreviewKind kind) {
    const start = 0.0;
    const pattern = 4.0;
    final offsets = switch (kind) {
      StagePreviewKind.shortHairs => const <(double, HairKind)>[
        (0, HairKind.short),
        (1, HairKind.short),
        (2, HairKind.short),
        (3, HairKind.short),
      ],
      StagePreviewKind.curlyHairs => const [
        (0, HairKind.short),
        (1.5, HairKind.long),
        (3, HairKind.short),
      ],
      // Three hairs on each half, so either half can be covered.
      _ => const [
        (0, HairKind.short),
        (0.5, HairKind.short),
        (1, HairKind.short),
        (1.5, HairKind.long),
        (2, HairKind.short),
        (2.5, HairKind.short),
        (3, HairKind.short),
      ],
    };
    return RhythmChart(
      title: 'Preview',
      timeline: BeatTimeline(const [TempoPoint(beat: 0, bpm: _bpm)]),
      sections: [
        RhythmSection(
          index: 0,
          startBeat: start,
          patternLength: pattern,
          hairs: [
            for (final (index, (offset, kind)) in offsets.indexed)
              HairCue(
                id: index,
                sectionIndex: 0,
                localIndex: index,
                growBeat: start + offset,
                targetBeat: start + offset + pattern,
                track: 0,
                kind: kind,
                holdBeats: kind == HairKind.long ? 0.5 : 0,
              ),
          ],
        ),
      ],
      endBeat: start + pattern * 2 + _tailBeats,
      tickBeats: 0.5,
    );
  }
}

class _StagePreviewState extends State<StagePreview>
    with SingleTickerProviderStateMixin {
  static const _leadInBeats = 0.75;

  late final RhythmChart _chart = StagePreview.chartFor(widget.kind);

  late final double _firstBeat = _chart.sections.first.startBeat - _leadInBeats;
  late final double _lastBeat =
      _chart.sections.first.endBeat + StagePreview._tailBeats;
  late final AnimationController _loop = AnimationController(
    vsync: this,
    duration: Duration(
      microseconds: ((_lastBeat - _firstBeat) * 60 / StagePreview._bpm * 1e6)
          .round(),
    ),
  );
  final StageScene _scene = StageScene();
  late GameplayRun _run;
  var _nextCue = 0;
  var _lastValue = 0.0;

  @override
  void initState() {
    super.initState();
    _restart();
    _loop
      ..addListener(_tick)
      ..repeat();
  }

  void _restart() {
    _run = GameplayRun(
      _chart,
      random: math.Random(1),
      rules: switch (widget.kind) {
        StagePreviewKind.hard || StagePreviewKind.remember => ModeRules.hard,
        _ => ModeRules.normal,
      },
      authoredCovers: switch (widget.kind) {
        StagePreviewKind.hard => const {0: RememberCoverMode.left},
        StagePreviewKind.remember => const {0: RememberCoverMode.full},
        _ => const {},
      },
    );
    _scene.begin(_run);
    _nextCue = 0;
  }

  /// Advances the scene and plays every hair whose beat has come.
  void _tick() {
    if (_loop.value < _lastValue) _restart();
    _lastValue = _loop.value;
    final beat = _firstBeat + (_lastBeat - _firstBeat) * _loop.value;
    final position = _chart.timeline.durationAtBeat(beat);
    _scene.moveTo(position, beat: beat);

    final session = _run.session;
    final hairs = _chart.hairs;
    while (_nextCue < hairs.length && hairs[_nextCue].targetBeat <= beat) {
      final cue = hairs[_nextCue++];
      _scene.pincerSnapped();
      session.registerPress(_chart.timeline.durationAtBeat(cue.targetBeat));
      if (!cue.isLong) _scene.shortHairPlucked(cue);
    }
    if (session.completeHoldIfDue(position)?.cue case final runtime?) {
      _scene.longHairReleased(runtime);
    }
  }

  @override
  void dispose() {
    _loop
      ..removeListener(_tick)
      ..dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final palette = RhythmPalette.of(context);
    return AspectRatio(
      aspectRatio: 4 / 3,
      child: DecoratedBox(
        position: DecorationPosition.foreground,
        decoration: ShapeDecoration(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(22),
            side: BorderSide(color: palette.ink, width: 4),
          ),
        ),
        // The stage is laid out for the full screen, so it is drawn at the
        // screen's size and scaled into the frame, cropping the sides.
        child: ClipRRect(
          borderRadius: BorderRadius.circular(22),
          child: IgnorePointer(
            child: FittedBox(
              fit: BoxFit.cover,
              child: SizedBox.fromSize(
                size: MediaQuery.sizeOf(context),
                child: GardenStage(
                  scene: _scene,
                  repaint: _loop,
                  sprites: widget.sprites,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
