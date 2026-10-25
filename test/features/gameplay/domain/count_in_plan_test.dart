import 'package:flutter_test/flutter_test.dart';
import 'package:rhythm_tweezers/src/features/gameplay/domain/count_in_plan.dart';
import 'package:rhythm_tweezers/src/features/levels/domain/rhythm_chart.dart';

void main() {
  test('a slow song counts in one beat per word', () {
    final plan = CountInPlan.forTimeline(
      BeatTimeline(const [TempoPoint(beat: 0, bpm: 95)]),
    );

    expect(plan.step.inMicroseconds, closeTo(631579, 1));
    expect(plan.downbeat, Duration.zero);
    expect(plan.readyBeforeStart, plan.step * 2);
    expect(plan.goBeforeStart, plan.step);
  });

  test('a fast song doubles the step so the voice fits', () {
    final plan = CountInPlan.forTimeline(
      BeatTimeline(const [TempoPoint(beat: 0, bpm: 180)]),
    );

    // One beat is 333 ms, under the 400 ms minimum.
    expect(plan.step.inMicroseconds, closeTo(666667, 1));
  });

  test('an audio offset moves the count-in onto the chart grid', () {
    const offset = Duration(microseconds: 161905);
    final plan = CountInPlan.forTimeline(
      BeatTimeline(const [
        TempoPoint(beat: 0, bpm: 95),
      ], audioStartOffset: offset),
    );

    expect(plan.downbeat, offset);
    expect(plan.goBeforeStart, plan.step - offset);
  });

  test('resuming mid-beat leads into the next beat', () {
    final timeline = BeatTimeline(const [TempoPoint(beat: 0, bpm: 120)]);
    final plan = CountInPlan.forTimeline(
      timeline,
      from: timeline.durationAtBeat(10.25),
    );

    expect(plan.downbeat, const Duration(milliseconds: 375));
    expect(plan.step, const Duration(milliseconds: 500));
  });

  test('the lead always keeps READY in the future', () {
    final plan = CountInPlan.forTimeline(
      BeatTimeline(const [TempoPoint(beat: 0, bpm: 120)]),
    );
    const margin = Duration(milliseconds: 120);

    expect(plan.leadWithMargin(margin), const Duration(milliseconds: 1120));
  });
}
