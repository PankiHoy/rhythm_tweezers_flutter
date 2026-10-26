import 'dart:math' as math;

import 'package:flutter/foundation.dart';

import '../../../levels/domain/rhythm_chart.dart';
import '../../application/gameplay_run.dart';
import '../../domain/game_session.dart';
import '../../domain/remember_cover_sequence.dart';
import 'pluck_effect_event.dart';
import 'stage_reactions.dart';
import 'stage_scene_view.dart';
import 'stage_section_layout.dart';

/// Turns the song position and judged input into what the stage shows.
///
/// The scene lives as long as its screen. [begin] swaps in a new run; the
/// per-run state is replaced as a whole, never reset field by field.
/// Section lookups are resolved once per [moveTo], so the renderer only
/// reads fields.
final class StageScene implements StageSceneView {
  GameplayRun? _run;
  StageSectionLayout? _layout;
  StageReactions? _reactions;
  Duration _position = Duration.zero;
  double _beat = 0;
  int? _workspaceIndex;
  RhythmSection? _visibleSection;
  PluckEffectEvent? _pluckEffectEvent;
  int _pluckEffectSerial = 0;

  /// Starts showing [run] from the top of its song.
  void begin(GameplayRun run) {
    _run = run;
    if (!identical(_layout?.chart, run.chart)) {
      _layout = StageSectionLayout(run.chart);
    }
    _reactions = StageReactions(run.chart);
    _pluckEffectEvent = null;
    moveTo(Duration.zero, beat: 0);
  }

  /// Moves the stage clock. [beat] is derived from the tempo map unless the
  /// caller already knows it.
  void moveTo(Duration position, {double? beat}) {
    final run = _run;
    if (run == null) return;
    _position = position;
    final nextBeat = _beat = beat ?? run.chart.timeline.beatAt(position);
    _workspaceIndex = _layout!.workspaceIndexAt(nextBeat);
    _visibleSection = run.chart.sectionAt(nextBeat);
  }

  @visibleForTesting
  void moveToBeat(double beat) {
    final timeline = _run?.chart.timeline;
    if (timeline == null) return;
    moveTo(timeline.durationAtBeat(beat), beat: beat);
  }

  /// A short hair was plucked at the current position.
  /// The player tapped: the tweezers snap and jab, hair or no hair.
  void pincerSnapped() => _reactions?.recordSnap(beat: _beat);

  void shortHairPlucked(HairCue cue) {
    _recordPluck(cue, beat: _beat);
    _emitPluckEffect(cue, jawBeat: _beat, pullProgress: 0);
  }

  /// A held curly hair came out on its authored release beat.
  void longHairReleased(CueRuntime runtime) {
    final run = _run;
    if (run == null) return;
    final cue = runtime.cue;
    final releaseBeat = run.chart.timeline.beatAt(runtime.releasePosition);
    _recordPluck(cue, beat: releaseBeat);
    _emitPluckEffect(cue, jawBeat: cue.targetBeat, pullProgress: 1);
    _reactions?.startPincerCatchUp(fromBeat: cue.targetBeat, beat: releaseBeat);
  }

  /// Drops the pincer straight back onto the clock, e.g. on pause.
  void cancelPincerCatchUp() => _reactions?.cancelPincerCatchUp();

  /// Position in the chart's section list of the workspace vegetable.
  int? get workspaceIndex => _workspaceIndex;

  @override
  Duration get position => _position;

  @override
  double get beat => _beat;

  @override
  GameSessionView? get session => _run?.session;

  @override
  RhythmSection? get visibleSection => _visibleSection;

  @override
  RhythmSection? get workspaceSection {
    final index = _workspaceIndex;
    return index == null ? null : _run!.chart.sections[index];
  }

  @override
  RhythmSection? get nextWorkspaceSection {
    final current = workspaceSection;
    return current == null ? null : _layout!.nextAfter(current);
  }

  @override
  double get sectionSlideProgress {
    final current = workspaceSection;
    if (current == null || _layout!.nextAfter(current) == null) return 0;
    return (_beat - (current.endBeat - 1)).clamp(0.0, 1.0);
  }

  @override
  int vegetableSkinForSection(int sectionIndex) =>
      _layout?.skinFor(sectionIndex) ?? 0;

  @override
  RememberCoverMode rememberCoverForSection(int sectionIndex) =>
      _run?.coverModes[sectionIndex] ?? RememberCoverMode.none;

  @override
  double rememberCoverProgressFor(RhythmSection section) {
    final run = _run;
    if (run == null ||
        rememberCoverForSection(section.index) == RememberCoverMode.none) {
      return 0;
    }
    final entranceBeats = math.max(
      run.chart.tickBeats,
      math.min(1.0, section.patternLength / 4),
    );
    final entranceStart = section.responseStartBeat - entranceBeats;
    return ((_beat - entranceStart) / entranceBeats).clamp(0.0, 1.0);
  }

  /// The rhythm clock never pauses. Only the visual pincer is held on a curly
  /// hair, then eased back to the clock over one authored tick.
  @override
  double get pincerBeat {
    final activeHold = _run?.session.activeHold;
    if (activeHold != null) return activeHold.cue.targetBeat;

    final reactions = _reactions;
    final from = reactions?.pincerCatchUpFromBeat;
    if (reactions == null || from == null) return _beat;
    final t = reactions.pincerCatchUpProgress(_beat);
    if (t <= 0) return from;
    if (t >= 1) return _beat;
    final eased = 1 - math.pow(1 - t, 3).toDouble();
    return from + (_beat - from) * eased;
  }

  /// Radial pull is separate from travel along the beard. During a curly-hair
  /// hold the pincer keeps its authored horizontal position but pulls outward
  /// continuously from capture beat to release beat.
  @override
  double get longPullProgress {
    final activeHold = _run?.session.activeHold;
    if (activeHold != null) {
      final cue = activeHold.cue;
      return ((_beat - cue.targetBeat) / math.max(cue.holdBeats, 0.000001))
          .clamp(0.0, 1.0);
    }
    final reactions = _reactions;
    if (reactions == null || reactions.pincerCatchUpFromBeat == null) return 0;
    return (1 - reactions.pincerCatchUpProgress(_beat)).clamp(0.0, 1.0);
  }

  @override
  double get pincerLunge => _reactions?.pincerLungeAt(_beat) ?? 0;

  @override
  bool get pincerClosed =>
      _run?.session.activeHold != null ||
      (_reactions?.pincerClosedAt(_beat) ?? false);

  @override
  double get sectionSmileProgress {
    final section = _visibleSection;
    if (section == null) return 0;
    return _reactions?.smileProgress(_beat, sectionIndex: section.index) ?? 0;
  }

  @override
  int get visibleSectionPluckCount {
    final section = _visibleSection;
    return section == null ? 0 : _reactions?.pluckCountFor(section.index) ?? 0;
  }

  @override
  double get onionLift => _reactions?.onionLift(_beat) ?? 0;

  @override
  double get faceReactionProgress =>
      _reactions?.faceReactionProgress(_beat) ?? 0;

  @override
  PluckEffectEvent? get pluckEffectEvent => _pluckEffectEvent;

  void _recordPluck(HairCue cue, {required double beat}) {
    _reactions?.recordPluck(
      cue,
      beat: beat,
      completesSection: _layout?.isLastCueOfSection(cue) ?? false,
    );
  }

  void _emitPluckEffect(
    HairCue cue, {
    required double jawBeat,
    required double pullProgress,
  }) {
    _pluckEffectEvent = PluckEffectEvent(
      serial: ++_pluckEffectSerial,
      cue: cue,
      jawBeat: jawBeat,
      pullProgress: pullProgress,
    );
  }
}
