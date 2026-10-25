import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

import '../rendering/garden_assets.dart';

/// Provides the app-wide decoded [StageArt] once startup has loaded it.
///
/// Consumers must cope with `null` (still loading, or art failed to decode)
/// by drawing a fallback.
final class StageArtScope extends InheritedWidget {
  const StageArtScope({super.key, required this.art, required super.child});

  final ValueListenable<StageArt?> art;

  static ValueListenable<StageArt?>? maybeOf(BuildContext context) =>
      context.getInheritedWidgetOfExactType<StageArtScope>()?.art;

  @override
  bool updateShouldNotify(StageArtScope oldWidget) => art != oldWidget.art;
}
