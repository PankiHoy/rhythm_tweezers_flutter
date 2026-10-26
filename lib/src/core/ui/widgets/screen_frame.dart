import 'dart:math' as math;

import 'package:flutter/widgets.dart';

/// The one margin every screen keeps from its edges, so corner controls and
/// edge content sit in the same place on every screen and nothing jumps
/// between them.
///
/// Each side is the larger of the safe-area inset and [margin]: on a phone
/// with a notch the insets win; elsewhere the margin keeps controls off the
/// edge.
final class ScreenFrame extends StatelessWidget {
  const ScreenFrame({
    super.key,
    required this.child,
    this.left = true,
    this.right = true,
  });

  static const margin = EdgeInsets.fromLTRB(24, 16, 24, 14);

  /// Content that scrolls under a side (the level row) passes false and
  /// rests at [insetsOf] instead.
  final bool left;
  final bool right;
  final Widget child;

  /// Where framed content starts on each side.
  static EdgeInsets insetsOf(BuildContext context) {
    final safe = MediaQuery.paddingOf(context);
    return EdgeInsets.fromLTRB(
      math.max(safe.left, margin.left),
      math.max(safe.top, margin.top),
      math.max(safe.right, margin.right),
      math.max(safe.bottom, margin.bottom),
    );
  }

  @override
  Widget build(BuildContext context) => SafeArea(
    left: left,
    right: right,
    minimum: EdgeInsets.fromLTRB(
      left ? margin.left : 0,
      margin.top,
      right ? margin.right : 0,
      margin.bottom,
    ),
    child: child,
  );
}
