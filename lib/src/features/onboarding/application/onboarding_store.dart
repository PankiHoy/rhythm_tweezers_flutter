import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../../core/diagnostics/app_logger.dart';

/// Persists whether the player has finished or skipped the onboarding.
abstract interface class OnboardingRepository {
  Future<bool> isCompleted();
  Future<void> markCompleted();
}

/// In-memory onboarding flag, loaded behind the splash and saved in the
/// background, so navigation can read it synchronously.
final class OnboardingStore {
  OnboardingStore({required this._repository, required this._logger});

  final OnboardingRepository _repository;
  final AppLogger _logger;
  Future<void>? _loading;
  Future<void> _pendingWrite = Future.value();
  var _completed = false;

  bool get isCompleted => _completed;

  Future<void> load() => _loading ??= _load();

  /// A failed read counts as not completed: replaying the onboarding is
  /// harmless, skipping it for a new player is not.
  Future<void> _load() async {
    try {
      _completed = _completed || await _repository.isCompleted();
    } catch (error, stackTrace) {
      _logger.error(
        'Could not read the onboarding state.',
        error: error,
        stackTrace: stackTrace,
      );
    }
  }

  void complete() {
    if (_completed) return;
    _completed = true;
    _pendingWrite = _pendingWrite.then((_) async {
      try {
        await _repository.markCompleted();
      } catch (error, stackTrace) {
        _logger.error(
          'Could not save the onboarding state.',
          error: error,
          stackTrace: stackTrace,
        );
      }
    });
  }

  /// Completes once every write requested so far has finished.
  @visibleForTesting
  Future<void> get idle => _pendingWrite;
}
