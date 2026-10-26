import 'package:flutter_test/flutter_test.dart';
import 'package:rhythm_tweezers/src/features/onboarding/application/onboarding_store.dart';

import '../../support/gameplay_fakes.dart';

final class _MemoryOnboardingRepository implements OnboardingRepository {
  bool completed = false;
  bool failReads = false;
  bool failWrites = false;
  int writes = 0;

  @override
  Future<bool> isCompleted() async {
    if (failReads) throw StateError('unreadable');
    return completed;
  }

  @override
  Future<void> markCompleted() async {
    writes++;
    if (failWrites) throw StateError('disk full');
    completed = true;
  }
}

void main() {
  test('loads the saved flag once', () async {
    final repository = _MemoryOnboardingRepository()..completed = true;
    final store = OnboardingStore(
      repository: repository,
      logger: RecordingLogger(),
    );

    expect(store.isCompleted, isFalse);
    await store.load();
    expect(store.isCompleted, isTrue);
  });

  test('completing is synchronous and written once', () async {
    final repository = _MemoryOnboardingRepository();
    final store = OnboardingStore(
      repository: repository,
      logger: RecordingLogger(),
    );
    await store.load();

    store
      ..complete()
      ..complete();
    expect(store.isCompleted, isTrue);
    await store.idle;
    expect(repository.writes, 1);
    expect(repository.completed, isTrue);
  });

  test('storage failures are logged; a failed read means not done', () async {
    final repository = _MemoryOnboardingRepository()
      ..failReads = true
      ..failWrites = true;
    final logger = RecordingLogger();
    final store = OnboardingStore(repository: repository, logger: logger);

    await store.load();
    expect(store.isCompleted, isFalse);
    store.complete();
    await store.idle;

    expect(store.isCompleted, isTrue, reason: 'kept for the session');
    expect(logger.errors, hasLength(2));
  });
}
