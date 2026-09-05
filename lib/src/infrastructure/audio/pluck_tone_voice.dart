final class PluckToneVoice {
  const PluckToneVoice({required this.sampleIndex, required this.playSpeed});

  final int sampleIndex;
  final double playSpeed;
}

/// Selects one supplied scale sample and holds the final supplied tone for
/// runs longer than the available sample set.
PluckToneVoice pluckToneVoiceFor(int toneIndex, {int sampleCount = 8}) {
  if (sampleCount <= 0) {
    throw ArgumentError.value(sampleCount, 'sampleCount', 'must be positive');
  }
  final safeIndex = toneIndex.clamp(0, sampleCount - 1);
  return PluckToneVoice(sampleIndex: safeIndex, playSpeed: 1);
}
