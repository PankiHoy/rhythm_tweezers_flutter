import '../../../levels/domain/rhythm_chart.dart';
import '../../domain/game_session.dart';
import '../../domain/remember_cover_sequence.dart';
import 'pluck_effect_event.dart';

/// Read-only stage projection consumed by the renderer.
///
/// Everything here is already resolved for the current frame; reading it
/// never advances gameplay.
abstract interface class StageSceneView {
  Duration get position;
  double get beat;

  /// Judgement state of the current run; null until a level is loaded.
  GameSessionView? get session;

  /// Section whose call-and-response window contains the current beat.
  RhythmSection? get visibleSection;

  /// Vegetable on the workspace, and the one sliding in after it.
  RhythmSection? get workspaceSection;
  RhythmSection? get nextWorkspaceSection;

  /// 0–1 over the last beat of a section, as the next vegetable slides in.
  double get sectionSlideProgress;

  int vegetableSkinForSection(int sectionIndex);
  RememberCoverMode rememberCoverForSection(int sectionIndex);
  double rememberCoverProgressFor(RhythmSection section);

  /// Beat the pincer is drawn at; it lags the clock around a curly hair.
  double get pincerBeat;

  /// 0–1 outward pull of the pincer along a held curly hair.
  double get longPullProgress;

  /// 0–1 inward jab of the pincer after a tap.
  double get pincerLunge;
  bool get pincerClosed;

  double get sectionSmileProgress;
  int get visibleSectionPluckCount;
  double get onionLift;
  double get faceReactionProgress;

  /// Latest pluck burst, or null before the first one of a run.
  PluckEffectEvent? get pluckEffectEvent;
}
