sealed class GameplayFailure implements Exception {
  const GameplayFailure({required this.message, this.cause, this.stackTrace});

  final String message;
  final Object? cause;
  final StackTrace? stackTrace;
}

final class LevelLoadFailure extends GameplayFailure {
  const LevelLoadFailure([Object? cause, StackTrace? stackTrace])
    : super(
        message: 'Could not load the level',
        cause: cause,
        stackTrace: stackTrace,
      );
}

final class AudioPreparationFailure extends GameplayFailure {
  const AudioPreparationFailure([Object? cause, StackTrace? stackTrace])
    : super(
        message: 'Could not prepare game audio',
        cause: cause,
        stackTrace: stackTrace,
      );
}
