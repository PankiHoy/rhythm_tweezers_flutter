import '../../../core/branding/app_brand.dart';
import '../domain/level_catalog.dart';

extension LevelDisplayName on LevelEntry {
  /// The level's own title, or its numbered label ("Level 4").
  String displayName(MenuCopy copy) => title ?? copy.levelLabel(number);
}
