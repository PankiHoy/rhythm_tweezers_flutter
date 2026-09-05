import 'dart:isolate';

import 'package:flutter/services.dart';

import '../../../features/levels/application/rhythm_level_repository.dart';
import '../../../features/levels/domain/level_id.dart';
import '../../../features/levels/domain/rhythm_level.dart';
import 'rhmm_c00_chart_parser.dart';

final class BundledRhythmLevelRepository implements RhythmLevelRepository {
  const BundledRhythmLevelRepository();

  static final _charts = <LevelId, String>{
    LevelId.bundledMvp: 'assets/riq/C00.bin',
  };

  static final _songs = <LevelId, String>{
    LevelId.bundledMvp: 'assets/audio/song.flac',
  };

  @override
  Future<RhythmLevel> load(LevelId id) async {
    final chartAssetPath = _charts[id];
    final songAssetPath = _songs[id];
    if (chartAssetPath == null || songAssetPath == null) {
      throw ArgumentError.value(id, 'id', 'Unknown bundled level');
    }
    final source = await rootBundle.load(chartAssetPath);
    final bytes = source.buffer.asUint8List(
      source.offsetInBytes,
      source.lengthInBytes,
    );
    final chart = await Isolate.run(
      () => const RhmmC00ChartParser().parse(bytes),
    );
    return RhythmLevel(
      id: id,
      chart: chart,
      audioSource: BundledLevelAudioSource(songAssetPath),
    );
  }
}
