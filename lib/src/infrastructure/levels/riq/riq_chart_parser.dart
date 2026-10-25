import 'dart:convert';

import '../../../features/levels/domain/rhythm_chart.dart';
import 'compact_chart_format.dart';
import 'legacy_riq_format.dart';
import 'remix_export_format.dart';
import 'riq_chart_format.dart';

/// Turns a JSON level archive into a validated [RhythmChart].
///
/// Input is bounded and every problem is reported as a [FormatException];
/// a chart is either complete or not built at all.
final class RiqChartParser {
  const RiqChartParser({this.formats = _defaultFormats});

  /// Largest archive accepted, in UTF-16 code units.
  static const maxSourceLength = 16 * 1024 * 1024;

  /// Checked in order; the legacy format accepts whatever is left.
  static const _defaultFormats = <RiqChartFormat>[
    CompactChartFormat(),
    RemixExportFormat(),
    LegacyRiqFormat(),
  ];

  final List<RiqChartFormat> formats;

  RhythmChart parse(String source) {
    if (source.length > maxSourceLength) {
      throw const FormatException('The level archive exceeds the 16 MB limit.');
    }
    try {
      final root = jsonDecode(source);
      if (root is! Map<String, dynamic>) {
        throw const FormatException('The RIQ root must be a JSON object.');
      }
      for (final format in formats) {
        if (format.accepts(root)) return format.parse(root);
      }
      throw const FormatException('Unsupported level archive format.');
    } on FormatException {
      rethrow;
    } catch (error) {
      throw FormatException('Malformed RIQ chart: $error');
    }
  }
}
