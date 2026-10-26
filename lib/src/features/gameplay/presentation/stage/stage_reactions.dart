import 'dart:math' as math;

import '../../../levels/domain/rhythm_chart.dart';
import 'pincer_snap.dart';

/// What the vegetable and the pincer are still reacting to in one run.
///
/// Every reaction is stored in beats when it happens, so reading its progress
/// each frame is plain arithmetic with no tempo-map lookup.
final class StageReactions {
  StageReactions(RhythmChart chart)
    : _tickBeats = chart.tickBeats,
      _smileBeats = math.min(chart.tickBeats, 1.0);

  /// How long the body jerk and face pulse last after a pluck.
  static const _onionReactionBeats = 0.5;
  static const _onionLiftHeight = 16.0;
  static const _onionRiseShare = 0.1;

  final double _tickBeats;
  final double _smileBeats;
  final Map<int, int> _pluckCounts = {};
  double? _lastPluckBeat;
  double? _lastSnapBeat;
  double? _smileBeat;
  int? _smilingSectionIndex;
  double? _catchUpStartBeat;
  double? _catchUpFromBeat;

  /// A hair left the vegetable at [beat].
  void recordPluck(
    HairCue cue, {
    required double beat,
    required bool completesSection,
  }) {
    _pluckCounts.update(
      cue.sectionIndex,
      (count) => count + 1,
      ifAbsent: () => 1,
    );
    _lastPluckBeat = beat;
    if (completesSection) {
      _smileBeat = beat;
      _smilingSectionIndex = cue.sectionIndex;
    }
  }

  /// The player tapped at [beat]: the tweezers snap whether or not a hair
  /// was there.
  void recordSnap({required double beat}) => _lastSnapBeat = beat;

  /// The pincer was held on [fromBeat] and rejoins the clock from [beat].
  void startPincerCatchUp({required double fromBeat, required double beat}) {
    _catchUpStartBeat = beat;
    _catchUpFromBeat = fromBeat;
  }

  void cancelPincerCatchUp() {
    _catchUpStartBeat = null;
    _catchUpFromBeat = null;
  }

  int pluckCountFor(int sectionIndex) => _pluckCounts[sectionIndex] ?? 0;

  /// Beat the pincer was held on, while it is still catching up.
  double? get pincerCatchUpFromBeat => _catchUpFromBeat;

  /// 0 when the catch-up starts, 1 once the pincer is back on the clock (or
  /// when there is nothing to catch up).
  double pincerCatchUpProgress(double beat) {
    final started = _catchUpStartBeat;
    if (started == null) return 1;
    return ((beat - started) / _tickBeats).clamp(0.0, 1.0);
  }

  /// The jaws are shut through a snap, and for one authored tick after a
  /// pluck (a curly hair is plucked when it is released, not tapped).
  bool pincerClosedAt(double beat) {
    final snapped = _lastSnapBeat;
    if (snapped != null && PincerSnap.closedAt(beat - snapped)) return true;
    final plucked = _lastPluckBeat;
    if (plucked == null) return false;
    final elapsed = beat - plucked;
    return elapsed >= 0 && elapsed < _tickBeats;
  }

  /// How far in the tweezers are jabbing, 0–1.
  double pincerLungeAt(double beat) {
    final snapped = _lastSnapBeat;
    return snapped == null ? 0 : PincerSnap.depthAt(beat - snapped);
  }

  double smileProgress(double beat, {required int sectionIndex}) {
    final started = _smileBeat;
    if (started == null || sectionIndex != _smilingSectionIndex) return 0;
    final elapsed = beat - started;
    if (elapsed < 0) return 0;
    return (elapsed / _smileBeats).clamp(0.0, 1.0);
  }

  /// Vertical jerk of the body: a fast rise, then a slow settle.
  double onionLift(double beat) {
    final progress = _onionReactionProgress(beat);
    if (progress == 0) return 0;
    if (progress < _onionRiseShare) {
      final rise = progress / _onionRiseShare;
      return _onionLiftHeight * (1 - math.pow(1 - rise, 3).toDouble());
    }
    final settle = (progress - _onionRiseShare) / (1 - _onionRiseShare);
    return _onionLiftHeight * math.pow(1 - settle, 3).toDouble();
  }

  /// One normalized pulse used only to select authored face/eye sprites.
  double faceReactionProgress(double beat) {
    final progress = _onionReactionProgress(beat);
    if (progress <= 0 || progress >= 1) return 0;
    return math.sin(progress * math.pi).clamp(0.0, 1.0);
  }

  double _onionReactionProgress(double beat) {
    final plucked = _lastPluckBeat;
    if (plucked == null) return 0;
    final elapsed = beat - plucked;
    if (elapsed <= 0 || elapsed >= _onionReactionBeats) return 0;
    return elapsed / _onionReactionBeats;
  }
}
