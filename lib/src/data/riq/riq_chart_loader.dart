import 'package:flutter/services.dart';

import '../../application/ports/rhythm_chart_source.dart';
import '../../domain/rhythm/rhythm_chart.dart';
import 'rhmm_c00_chart_parser.dart';

class RiqChartLoader implements RhythmChartSource {
  const RiqChartLoader({this.assetPath = 'assets/riq/C00.bin'});

  final String assetPath;

  @override
  Future<RhythmChart> load() async {
    final source = await rootBundle.load(assetPath);
    return const RhmmC00ChartParser().parse(
      source.buffer.asUint8List(source.offsetInBytes, source.lengthInBytes),
    );
  }
}
