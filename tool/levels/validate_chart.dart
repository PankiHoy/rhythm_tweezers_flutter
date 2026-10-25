// Parses a chart with the game's own parser and prints a one-line summary.
//
// Usage: dart run tool/levels/validate_chart.dart path/to/remix.json
// Exits non-zero (with the parser's message) when the chart is unusable.
import 'dart:io';

import 'package:rhythm_tweezers/src/infrastructure/levels/riq/riq_chart_parser.dart';

void main(List<String> args) {
  if (args.length != 1) {
    stderr.writeln('usage: validate_chart.dart <remix.json>');
    exit(64);
  }
  try {
    final chart = const RiqChartParser().parse(
      File(args.single).readAsStringSync(),
    );
    final long = chart.hairs.where((cue) => cue.isLong).length;
    final bpm = chart.timeline.points.map((point) => point.bpm).toSet();
    stdout.writeln(
      'ok sections=${chart.sections.length} hairs=${chart.noteCount} '
      'curly=$long bpm=${bpm.join('/')} '
      'length=${(chart.duration.inMilliseconds / 1000).toStringAsFixed(1)}s',
    );
  } on FormatException catch (error) {
    stderr.writeln('invalid chart: ${error.message}');
    exit(1);
  }
}
