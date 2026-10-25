import '../domain/level_catalog.dart';

abstract interface class LevelCatalogRepository {
  Future<LevelCatalog> loadCatalog();
}
