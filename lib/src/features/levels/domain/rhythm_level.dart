import 'level_id.dart';
import 'rhythm_chart.dart';

sealed class LevelAudioSource {
  const LevelAudioSource();
}

final class BundledLevelAudioSource extends LevelAudioSource {
  const BundledLevelAudioSource(this.assetPath);

  final String assetPath;
}

final class LocalLevelAudioSource extends LevelAudioSource {
  const LocalLevelAudioSource(this.filePath);

  final String filePath;
}

final class RhythmLevel {
  const RhythmLevel({
    required this.id,
    required this.chart,
    required this.audioSource,
  });

  final LevelId id;
  final RhythmChart chart;
  final LevelAudioSource audioSource;
}
