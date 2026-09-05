import '../../domain/rhythm/rhythm_chart.dart';

/// Application boundary for obtaining a level chart.
///
/// The gameplay controller does not care whether the chart comes from a bundled
/// binary, a user-selected archive, or a remote source in a future iteration.
abstract interface class RhythmChartSource {
  Future<RhythmChart> load();
}
