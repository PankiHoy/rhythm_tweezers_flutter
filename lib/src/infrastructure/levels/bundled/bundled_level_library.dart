import 'dart:convert';
import 'dart:isolate';

import 'package:flutter/services.dart';

import '../../../features/levels/application/level_catalog_repository.dart';
import '../../../features/levels/application/rhythm_level_repository.dart';
import '../../../features/levels/domain/game_mode.dart';
import '../../../features/levels/domain/level_catalog.dart';
import '../../../features/levels/domain/level_id.dart';
import '../../../features/levels/domain/rhythm_level.dart';
import '../riq/riq_chart_parser.dart';

/// Serves bundled level packages described by `assets/levels/catalog.json`.
///
/// Each package is a folder with one Remix chart and one music file. The
/// manifest is the single place that lists, orders, and gates bundled levels.
final class BundledLevelLibrary
    implements LevelCatalogRepository, RhythmLevelRepository {
  BundledLevelLibrary({
    AssetBundle? bundle,
    this.manifestPath = 'assets/levels/catalog.json',
  }) : _bundle = bundle ?? rootBundle;

  final AssetBundle _bundle;
  final String manifestPath;
  Future<BundledCatalogManifest>? _manifest;

  @override
  Future<LevelCatalog> loadCatalog() async => (await _loadManifest()).catalog;

  @override
  Future<RhythmLevel> load(LevelId id) async {
    final package = (await _loadManifest()).packages[id];
    if (package == null) {
      throw ArgumentError.value(id, 'id', 'Unknown bundled level');
    }
    final source = await _bundle.loadString(package.chartAssetPath);
    final chart = await Isolate.run(() => const RiqChartParser().parse(source));
    return RhythmLevel(
      id: id,
      chart: chart,
      audioSource: BundledLevelAudioSource(package.musicAssetPath),
    );
  }

  Future<BundledCatalogManifest> _loadManifest() => _manifest ??= _bundle
      .loadString(manifestPath, cache: false)
      .then(BundledCatalogManifest.parse)
      .catchError((Object error, StackTrace stackTrace) {
        _manifest = null;
        Error.throwWithStackTrace(error, stackTrace);
      });
}

final class BundledPackage {
  const BundledPackage({
    required this.chartAssetPath,
    required this.musicAssetPath,
  });

  final String chartAssetPath;
  final String musicAssetPath;
}

/// Validated contents of the bundled catalog manifest.
final class BundledCatalogManifest {
  BundledCatalogManifest._(this.catalog, this.packages);

  static const format = 'rhythm-tweezers-catalog-v1';
  static const _maxLevels = 512;

  final LevelCatalog catalog;
  final Map<LevelId, BundledPackage> packages;

  factory BundledCatalogManifest.parse(String source) {
    final root = jsonDecode(source);
    if (root is! Map<String, dynamic> || root['format'] != format) {
      throw const FormatException('Unsupported level catalog format.');
    }
    final rawLevels = root['levels'];
    if (rawLevels is! List<dynamic> ||
        rawLevels.isEmpty ||
        rawLevels.length > _maxLevels) {
      throw const FormatException('The level catalog has no valid levels.');
    }

    final entries = <LevelEntry>[];
    final packages = <LevelId, BundledPackage>{};
    for (var index = 0; index < rawLevels.length; index++) {
      final raw = rawLevels[index];
      if (raw is! Map<String, dynamic>) {
        throw FormatException('Level $index is not an object.');
      }
      final id = LevelId(_string(raw, 'id', index));
      final title = raw['title'];
      if (title != null && (title is! String || title.trim().isEmpty)) {
        throw FormatException('Level $index has an invalid "title".');
      }
      // A reserved slot needs no package; it shows as "coming soon".
      final comingSoon = raw['comingSoon'] == true;
      entries.add(
        LevelEntry(
          id: id,
          number: index + 1,
          title: title as String?,
          unlock: _unlock(raw['unlock'], index),
          available: !comingSoon,
        ),
      );
      if (comingSoon) continue;
      final folder = _string(raw, 'package', index);
      packages[id] = BundledPackage(
        chartAssetPath: '$folder/${_string(raw, 'chart', index)}',
        musicAssetPath: '$folder/${_string(raw, 'music', index)}',
      );
    }
    try {
      return BundledCatalogManifest._(LevelCatalog(entries), packages);
    } on ArgumentError catch (error) {
      throw FormatException('Invalid level catalog: ${error.message}');
    }
  }

  static String _string(Map<String, dynamic> raw, String key, int index) {
    final value = raw[key];
    if (value is! String || value.trim().isEmpty) {
      throw FormatException('Level $index needs a non-empty "$key".');
    }
    return value;
  }

  static UnlockRequirement _unlock(Object? raw, int index) {
    if (raw == null) return const AlwaysUnlocked();
    // `{"perfect": "<level id>"}`, optionally with `"mode": "hard"`;
    // the perfect counts on Normal unless a mode is named.
    if (raw is Map<String, dynamic> &&
        raw.keys.every(const {'perfect', 'mode'}.contains)) {
      final perfect = raw['perfect'];
      final mode = raw['mode'] == null
          ? GameMode.normal
          : GameMode.values.asNameMap()[raw['mode']];
      if (perfect is String && perfect.isNotEmpty && mode != null) {
        return PerfectClearRequirement(LevelId(perfect), mode: mode);
      }
    }
    throw FormatException('Level $index has an unsupported unlock rule.');
  }
}
