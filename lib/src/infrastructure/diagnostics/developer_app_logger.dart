import 'dart:developer' as developer;

import '../../core/diagnostics/app_logger.dart';

final class DeveloperAppLogger implements AppLogger {
  const DeveloperAppLogger();

  @override
  void info(String message) {
    developer.log(message, name: 'rhythm_tweezers');
  }

  @override
  void error(String message, {Object? error, StackTrace? stackTrace}) {
    developer.log(
      message,
      name: 'rhythm_tweezers',
      error: error,
      stackTrace: stackTrace,
      level: 1000,
    );
  }
}
