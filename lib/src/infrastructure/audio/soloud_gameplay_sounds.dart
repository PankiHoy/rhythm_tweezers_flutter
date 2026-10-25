import 'package:flutter_soloud/flutter_soloud.dart';

import '../../core/skin/game_skin.dart';
import '../../features/levels/domain/rhythm_level.dart';

/// Every native source one level plays: its song and the skin's samples.
///
/// Loading is all-or-nothing: if one file fails, the sources that did load
/// are released before the error is rethrown.
final class SoLoudGameplaySounds {
  SoLoudGameplaySounds._({
    required this.song,
    required this.hairSet,
    required this.longHairSet,
    required this.longPull,
    required this.longRelease,
    required this.sectionEnd,
    required this.nearPluck,
    required this.countInReady,
    required this.countInGo,
    required this.clearedFanfare,
    required this.cheer,
    required this.perfectPlucks,
  });

  final AudioSource song;
  final AudioSource hairSet;
  final AudioSource longHairSet;
  final AudioSource longPull;
  final AudioSource longRelease;
  final AudioSource sectionEnd;
  final AudioSource nearPluck;
  final AudioSource countInReady;
  final AudioSource countInGo;
  final AudioSource clearedFanfare;
  final AudioSource cheer;

  /// Tone ladder for consecutive perfect plucks, lowest first.
  final List<AudioSource> perfectPlucks;

  /// Everything except the song.
  late final List<AudioSource> effects = List.unmodifiable([
    hairSet,
    longHairSet,
    longPull,
    longRelease,
    sectionEnd,
    nearPluck,
    countInReady,
    countInGo,
    clearedFanfare,
    cheer,
    ...perfectPlucks,
  ]);

  static Future<SoLoudGameplaySounds> load(
    SoLoud mixer,
    SoundKit kit,
    LevelAudioSource songSource,
  ) async {
    final loaded = <AudioSource>[];
    final pending = <Future<AudioSource>>[];
    Future<AudioSource> start(Future<AudioSource> loading) {
      final tracked = loading.then((source) {
        loaded.add(source);
        return source;
      });
      pending.add(tracked);
      return tracked;
    }

    Future<AudioSource> sample(String assetPath) =>
        start(mixer.loadAsset(assetPath));

    // The song streams from disk; short samples are decoded into memory.
    final song = start(switch (songSource) {
      BundledLevelAudioSource(:final assetPath) => mixer.loadAsset(
        assetPath,
        mode: LoadMode.disk,
      ),
      LocalLevelAudioSource(:final filePath) => mixer.loadFile(
        filePath,
        mode: LoadMode.disk,
      ),
    });
    final hairSet = sample(kit.hairSet);
    final longHairSet = sample(kit.longHairSet);
    final longPull = sample(kit.longPull);
    final longRelease = sample(kit.longRelease);
    final sectionEnd = sample(kit.sectionEnd);
    final nearPluck = sample(kit.nearPluck);
    final countInReady = sample(kit.countInReady);
    final countInGo = sample(kit.countInGo);
    final clearedFanfare = sample(kit.clearedFanfare);
    final cheer = sample(kit.cheer);
    final perfectPlucks = [for (final path in kit.perfectPlucks) sample(path)];

    try {
      // Everything decodes in one parallel wave; the named futures below are
      // already complete once this returns.
      await Future.wait(pending);
      return SoLoudGameplaySounds._(
        song: await song,
        hairSet: await hairSet,
        longHairSet: await longHairSet,
        longPull: await longPull,
        longRelease: await longRelease,
        sectionEnd: await sectionEnd,
        nearPluck: await nearPluck,
        countInReady: await countInReady,
        countInGo: await countInGo,
        clearedFanfare: await clearedFanfare,
        cheer: await cheer,
        perfectPlucks: List.unmodifiable(await Future.wait(perfectPlucks)),
      );
    } catch (_) {
      for (final source in loaded) {
        await mixer.disposeSource(source);
      }
      rethrow;
    }
  }

  /// Frees this level's sources; the shared mixer stays up for menus.
  Future<void> dispose(SoLoud mixer) async {
    if (!mixer.isInitialized) return;
    await mixer.disposeSource(song);
    for (final source in effects) {
      await mixer.disposeSource(source);
    }
  }
}
