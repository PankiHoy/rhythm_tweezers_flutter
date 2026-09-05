import 'package:shared_preferences/shared_preferences.dart';

import '../../features/settings/application/gameplay_settings_repository.dart';
import '../../features/settings/domain/gameplay_settings.dart';

final class SharedPreferencesGameplaySettingsRepository
    implements GameplaySettingsRepository {
  SharedPreferencesGameplaySettingsRepository(this._preferences);

  static const _inputOffsetMicrosKey = 'gameplay.input_offset_micros';

  final SharedPreferencesAsync _preferences;

  @override
  Future<GameplaySettings> load() async {
    final offsetMicros = await _preferences.getInt(_inputOffsetMicrosKey) ?? 0;
    return GameplaySettings(
      inputOffset: Duration(microseconds: offsetMicros.clamp(-500000, 500000)),
    );
  }

  @override
  Future<void> save(GameplaySettings settings) {
    final offsetMicros = settings.inputOffset.inMicroseconds.clamp(
      -500000,
      500000,
    );
    return _preferences.setInt(_inputOffsetMicrosKey, offsetMicros);
  }
}
