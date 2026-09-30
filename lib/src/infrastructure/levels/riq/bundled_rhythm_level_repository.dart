import 'dart:isolate';

import 'package:flutter/services.dart';

import '../../../features/levels/application/rhythm_level_repository.dart';
import '../../../features/levels/domain/level_id.dart';
import '../../../features/levels/domain/rhythm_level.dart';
import 'riq_chart_parser.dart';

final class BundledRhythmLevelRepository implements RhythmLevelRepository {
  const BundledRhythmLevelRepository();

  // Change this one line to `_previousPackage` when manually switching the
  // bundled composition. There is intentionally no level-selection UI yet.
  static const _activePackage = _currentPackage;
  static const _currentPackage = _BundledPackage(
    chartAssetPath: 'assets/levels/current/remix.json',
    songAssetPath: 'assets/levels/current/music.mp3',
  );
  static const _previousPackage = _BundledPackage(
    chartAssetPath: 'assets/levels/previous/remix.json',
    songAssetPath: 'assets/levels/previous/music.flac',
  );

  @override
  Future<RhythmLevel> load(LevelId id) async {
    if (id != LevelId.bundledMvp) {
      throw ArgumentError.value(id, 'id', 'Unknown bundled level');
    }
    final source = await rootBundle.loadString(_activePackage.chartAssetPath);
    final chart = await Isolate.run(() => const RiqChartParser().parse(source));
    return RhythmLevel(
      id: id,
      chart: chart,
      audioSource: BundledLevelAudioSource(_activePackage.songAssetPath),
    );
  }
}

final class _BundledPackage {
  const _BundledPackage({
    required this.chartAssetPath,
    required this.songAssetPath,
  });

  final String chartAssetPath;
  final String songAssetPath;
}
