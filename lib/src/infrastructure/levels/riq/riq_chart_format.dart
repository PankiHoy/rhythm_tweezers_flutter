import '../../../features/levels/domain/rhythm_chart.dart';

/// One JSON dialect a level archive can be written in.
///
/// Supporting another editor's export means adding a format and listing it
/// in `RiqChartParser`; the existing ones stay untouched.
abstract interface class RiqChartFormat {
  /// Whether [root] is written in this dialect.
  bool accepts(Map<String, dynamic> root);

  /// Converts [root]; throws [FormatException] for invalid content.
  RhythmChart parse(Map<String, dynamic> root);
}
