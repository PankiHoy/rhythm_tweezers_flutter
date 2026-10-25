/// Runs one-time warm-up work behind the splash screen.
///
/// The splash stays up for at least [minimumDisplay] so the brand mark never
/// flashes on fast devices, and for as long as warm-up needs on slow ones.
final class AppStartup {
  AppStartup({
    required this._warmUp,
    this.minimumDisplay = const Duration(milliseconds: 1600),
    Future<void> Function(Duration duration)? delay,
  }) : _delay = delay ?? Future<void>.delayed;

  final Future<void> Function() _warmUp;
  final Future<void> Function(Duration duration) _delay;
  final Duration minimumDisplay;

  Future<void> run() async {
    await Future.wait([_warmUp(), _delay(minimumDisplay)]);
  }
}
