import 'package:flutter/widgets.dart';

enum UiSound {
  tap,
  back,
  denied,
  confirm,

  /// Sitar flourish as a level is chosen, over the entry wipe.
  levelStart,

  /// Picking a paused level back up.
  resume,

  /// Leaving a level for the level list.
  exitToLevels,
  resultLine,
  rankTryAgain,
  rankOk,
  rankSuperb,
  rankPerfect,
}

/// Menu sound effects and background music.
///
/// Gameplay input never goes through this port; it has its own low-latency
/// engine. Calls are fire-and-forget and must never throw into the UI.
abstract interface class UiAudio {
  Future<void> preload();
  void play(UiSound sound);

  /// Starts or fades back in the menu loop. Safe to call repeatedly.
  void resumeMenuMusic();

  /// Fades the menu loop out, e.g. while a level is on screen.
  void suspendMenuMusic();
}

final class SilentUiAudio implements UiAudio {
  const SilentUiAudio();

  @override
  Future<void> preload() async {}

  @override
  void play(UiSound sound) {}

  @override
  void resumeMenuMusic() {}

  @override
  void suspendMenuMusic() {}
}

final class UiAudioScope extends InheritedWidget {
  const UiAudioScope({super.key, required this.audio, required super.child});

  final UiAudio audio;

  /// Falls back to silence so widgets work in tests and previews.
  static UiAudio of(BuildContext context) =>
      context.getInheritedWidgetOfExactType<UiAudioScope>()?.audio ??
      const SilentUiAudio();

  @override
  bool updateShouldNotify(UiAudioScope oldWidget) => audio != oldWidget.audio;
}
