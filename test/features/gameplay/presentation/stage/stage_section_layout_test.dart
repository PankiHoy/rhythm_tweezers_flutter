import 'package:flutter_test/flutter_test.dart';
import 'package:rhythm_tweezers/src/features/gameplay/presentation/stage/stage_section_layout.dart';
import 'package:rhythm_tweezers/src/features/levels/domain/rhythm_chart.dart';

import '../../../../support/chart_fixtures.dart';

void main() {
  test('vegetable skins cycle through the three bodies', () {
    final layout = StageSectionLayout(chartWithSections([[], [], [], [], []]));

    expect(
      [for (var index = 0; index < 5; index++) layout.skinFor(index)],
      [0, 1, 2, 0, 1],
    );
    expect(layout.skinFor(99), 0);
  });

  test('the workspace holds a vegetable from its start until the next one', () {
    final chart = RhythmChart(
      title: 'Workspace',
      timeline: steadyTimeline(),
      sections: [
        RhythmSection(index: 0, startBeat: 4, patternLength: 2, hairs: []),
        RhythmSection(index: 1, startBeat: 12, patternLength: 2, hairs: []),
      ],
      endBeat: 20,
    );
    final layout = StageSectionLayout(chart);

    // Before the song reaches the first section it is already on stage.
    expect(layout.workspaceIndexAt(0), 0);
    expect(layout.workspaceIndexAt(4), 0);
    // It stays through the gap after its own window has closed.
    expect(layout.workspaceIndexAt(11.99), 0);
    expect(layout.workspaceIndexAt(12), 1);
    expect(layout.workspaceIndexAt(500), 1);
  });

  test('a chart without sections has no workspace', () {
    final chart = RhythmChart(
      title: 'Empty',
      timeline: steadyTimeline(),
      sections: const [],
      endBeat: 8,
    );

    expect(StageSectionLayout(chart).workspaceIndexAt(0), isNull);
  });

  test('sections know which vegetable slides in after them', () {
    final chart = chartWithSections([[], [], []]);
    final layout = StageSectionLayout(chart);

    expect(layout.nextAfter(chart.sections[0]), same(chart.sections[1]));
    expect(layout.nextAfter(chart.sections[2]), isNull);
  });

  test('the last hair of a section is the latest target, then the latest '
      'authored one', () {
    final chart = RhythmChart(
      title: 'Last cue',
      timeline: steadyTimeline(),
      sections: [
        RhythmSection(
          index: 0,
          startBeat: 0,
          patternLength: 4,
          hairs: [
            hairCue(id: 0, growBeat: 3),
            hairCue(id: 1, growBeat: 1, localIndex: 1),
            hairCue(id: 2, growBeat: 3, localIndex: 2),
          ],
        ),
        RhythmSection(index: 1, startBeat: 8, patternLength: 4, hairs: []),
      ],
      endBeat: 16,
    );
    final layout = StageSectionLayout(chart);

    expect(chart.hairs.map(layout.isLastCueOfSection), [false, false, true]);
  });
}
