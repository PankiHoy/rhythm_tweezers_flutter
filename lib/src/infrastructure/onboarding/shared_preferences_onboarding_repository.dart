import 'package:shared_preferences/shared_preferences.dart';

import '../../features/onboarding/application/onboarding_store.dart';

final class SharedPreferencesOnboardingRepository
    implements OnboardingRepository {
  SharedPreferencesOnboardingRepository(this._preferences);

  static const key = 'onboarding.completed.v1';

  final SharedPreferencesAsync _preferences;

  @override
  Future<bool> isCompleted() async => await _preferences.getBool(key) ?? false;

  @override
  Future<void> markCompleted() => _preferences.setBool(key, true);
}
