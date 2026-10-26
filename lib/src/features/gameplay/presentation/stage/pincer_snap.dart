import 'package:flutter/animation.dart';

/// The tweezers' snap on every tap, hair or no hair, as in the reference
/// game: the jaws shut and the tweezers jab in towards the vegetable, ease
/// back a little, hold, then open and return to their path.
///
/// Measured on the reference at 1280×720 and stored in beats, like every
/// stage reaction. Depth is a share of the jab's full reach.
abstract final class PincerSnap {
  /// The jab reaches full depth this fast: about one frame.
  static const _jabBeats = 0.06;

  /// It eases back to [_holdDepth] by here, and holds until [_returnStart].
  static const _settleEnd = 0.14;
  static const _holdDepth = 0.72;
  static const _returnStart = 0.38;

  /// The snap is over, back on the path.
  static const durationBeats = 0.5;

  /// The jaws stay shut through the jab and the hold.
  static const closedBeats = 0.42;

  /// How far in the tweezers are, 0–1, [elapsed] beats after the tap.
  static double depthAt(double elapsed) {
    if (elapsed < 0 || elapsed >= durationBeats) return 0;
    if (elapsed < _jabBeats) {
      return Curves.easeOutCubic.transform(elapsed / _jabBeats);
    }
    if (elapsed < _settleEnd) {
      final t = (elapsed - _jabBeats) / (_settleEnd - _jabBeats);
      return 1 - (1 - _holdDepth) * Curves.easeOut.transform(t);
    }
    if (elapsed < _returnStart) return _holdDepth;
    final t = (elapsed - _returnStart) / (durationBeats - _returnStart);
    return _holdDepth * (1 - Curves.easeInOut.transform(t));
  }

  static bool closedAt(double elapsed) => elapsed >= 0 && elapsed < closedBeats;
}
