import 'dart:math' as math;

import '../../levels/domain/rhythm_chart.dart';

enum TimingGrade { perfect, near, miss }

enum InputAction { none, shortPluck, holdStart, holdRelease }

final class TimingWindows {
  const TimingWindows({
    this.perfect = const Duration(milliseconds: 45),
    this.near = const Duration(milliseconds: 135),
  });

  final Duration perfect;
  final Duration near;
}

final class CueRuntime {
  CueRuntime(
    this.cue, {
    required this.targetPosition,
    required this.releasePosition,
  });

  final HairCue cue;
  final Duration targetPosition;
  final Duration releasePosition;
  TimingGrade? _grade;
  Duration? _judgedAt;
  Duration? _holdStartedAt;
  TimingGrade? _holdStartGrade;

  TimingGrade? get grade => _grade;
  Duration? get judgedAt => _judgedAt;
  Duration? get holdStartedAt => _holdStartedAt;
  TimingGrade? get holdStartGrade => _holdStartGrade;

  bool get isPending => grade == null && holdStartedAt == null;
  bool get isHolding => grade == null && holdStartedAt != null;
  bool get isUnresolved => grade == null;

  void _beginHold(Duration position, TimingGrade grade) {
    _holdStartedAt = position;
    _holdStartGrade = grade;
  }

  void _resolve(TimingGrade grade, Duration position) {
    _grade = grade;
    _judgedAt = position;
  }
}

final class TapJudgement {
  const TapJudgement({
    required this.grade,
    this.cue,
    required this.offset,
    this.action = InputAction.none,
  });

  final TimingGrade? grade;
  final CueRuntime? cue;
  final Duration offset;
  final InputAction action;

  bool get matched => cue != null;
}

/// Read-only projection consumed by rendering and result UI.
abstract interface class GameSessionView {
  CueRuntime? get activeHold;
  CueRuntime runtimeFor(HairCue cue);
  bool isSectionPerfect(RhythmSection section);
  int get perfectCount;
  int get nearCount;
  int get missCount;
  int get strayTaps;
  double get score;
}

final class GameSession implements GameSessionView {
  GameSession(this.chart, {this.windows = const TimingWindows()})
    : _cues = {
        for (final cue in chart.hairs)
          cue.id: CueRuntime(
            cue,
            targetPosition: chart.timeline.durationAtBeat(cue.targetBeat),
            releasePosition: chart.timeline.durationAtBeat(cue.releaseBeat),
          ),
      } {
    _orderedCues = _cues.values.toList()
      ..sort((a, b) => a.cue.targetBeat.compareTo(b.cue.targetBeat));
  }

  final RhythmChart chart;
  final TimingWindows windows;
  final Map<int, CueRuntime> _cues;
  late final List<CueRuntime> _orderedCues;
  int _expiryCursor = 0;
  CueRuntime? _activeHold;
  int _strayTaps = 0;

  @override
  CueRuntime? get activeHold => _activeHold;

  @override
  int get strayTaps => _strayTaps;

  TapJudgement registerTap(Duration position) => registerPress(position);

  TapJudgement registerPress(Duration position, {Duration? eventPosition}) {
    expireMisses(position);
    if (_activeHold != null) {
      return const TapJudgement(grade: TimingGrade.miss, offset: Duration.zero);
    }
    CueRuntime? closest;
    var closestMicros = windows.near.inMicroseconds + 1;
    final latestTarget = position + windows.near;

    for (var index = _expiryCursor; index < _orderedCues.length; index++) {
      final runtime = _orderedCues[index];
      if (!runtime.isPending) continue;
      final target = runtime.targetPosition;
      if (target > latestTarget) break;
      final distance = (position - target).inMicroseconds.abs();
      if (distance < closestMicros) {
        closest = runtime;
        closestMicros = distance;
      }
    }

    if (closest == null || closestMicros > windows.near.inMicroseconds) {
      _strayTaps++;
      return const TapJudgement(grade: TimingGrade.miss, offset: Duration.zero);
    }

    final target = closest.targetPosition;
    final offset = position - target;
    final grade = closestMicros <= windows.perfect.inMicroseconds
        ? TimingGrade.perfect
        : TimingGrade.near;
    if (closest.cue.isLong) {
      closest._beginHold(position, grade);
      _activeHold = closest;
      return TapJudgement(
        grade: grade,
        cue: closest,
        offset: offset,
        action: InputAction.holdStart,
      );
    }
    closest._resolve(grade, eventPosition ?? position);
    return TapJudgement(
      grade: grade,
      cue: closest,
      offset: offset,
      action: InputAction.shortPluck,
    );
  }

  TapJudgement registerRelease(Duration position, {Duration? eventPosition}) {
    final runtime = _activeHold;
    if (runtime == null) {
      return const TapJudgement(grade: TimingGrade.miss, offset: Duration.zero);
    }
    _activeHold = null;
    runtime._resolve(TimingGrade.miss, eventPosition ?? position);
    return TapJudgement(
      grade: TimingGrade.miss,
      cue: runtime,
      offset: position - runtime.releasePosition,
      action: InputAction.holdRelease,
    );
  }

  /// Completes a held curly hair on its authored release beat. The finger only
  /// has to remain down; release timing is owned by the rhythm clock.
  TapJudgement? completeHoldIfDue(Duration position) {
    final runtime = _activeHold;
    if (runtime == null) return null;
    final target = runtime.releasePosition;
    if (position < target) return null;

    _activeHold = null;
    final grade = runtime.holdStartGrade ?? TimingGrade.miss;
    runtime._resolve(grade, target);
    return TapJudgement(
      grade: grade,
      cue: runtime,
      offset: position - target,
      action: InputAction.holdRelease,
    );
  }

  /// Resolves overdue cues without allocating a result collection per frame.
  /// Returns whether an expired cue was a long hair whose pull voice must stop.
  bool expireMisses(Duration position) {
    var longHairExpired = false;
    while (_expiryCursor < _orderedCues.length) {
      final runtime = _orderedCues[_expiryCursor];
      if (!runtime.isPending) {
        if (runtime.isHolding) {
          final deadline = runtime.releasePosition + windows.near;
          if (position <= deadline) break;
          runtime._resolve(TimingGrade.miss, deadline);
          if (identical(_activeHold, runtime)) _activeHold = null;
          longHairExpired = true;
          _expiryCursor++;
          continue;
        }
        _expiryCursor++;
        continue;
      }
      final deadline = runtime.targetPosition + windows.near;
      if (position <= deadline) break;
      runtime._resolve(TimingGrade.miss, deadline);
      if (runtime.cue.isLong) longHairExpired = true;
      _expiryCursor++;
    }
    return longHairExpired;
  }

  void finish(Duration position) {
    _activeHold = null;
    for (final runtime in _cues.values.where((cue) => cue.isUnresolved)) {
      runtime._resolve(TimingGrade.miss, position);
    }
  }

  void cancelActiveHold(Duration position) {
    final runtime = _activeHold;
    if (runtime == null) return;
    _activeHold = null;
    runtime._resolve(TimingGrade.miss, position);
  }

  @override
  CueRuntime runtimeFor(HairCue cue) => _cues[cue.id]!;

  @override
  bool isSectionPerfect(RhythmSection section) =>
      section.hairs.isNotEmpty &&
      section.hairs.every(
        (cue) => runtimeFor(cue).grade == TimingGrade.perfect,
      );

  @override
  int get perfectCount =>
      _cues.values.where((cue) => cue.grade == TimingGrade.perfect).length;
  @override
  int get nearCount =>
      _cues.values.where((cue) => cue.grade == TimingGrade.near).length;
  @override
  int get missCount =>
      _cues.values.where((cue) => cue.grade == TimingGrade.miss).length;

  @override
  double get score {
    if (_cues.isEmpty) return 0;
    final points = perfectCount * 2 + nearCount;
    return math.max(0, math.min(1, points / (_cues.length * 2)));
  }
}
