import '../domain/level_catalog.dart';
import 'level_catalog_repository.dart';

/// Loads the catalog once during startup and serves it synchronously to
/// routes and view models afterwards.
final class LevelLibrary {
  LevelLibrary(this._repository);

  final LevelCatalogRepository _repository;
  LevelCatalog? _catalog;
  Future<LevelCatalog>? _loading;

  LevelCatalog? get catalog => _catalog;

  Future<LevelCatalog> load() {
    final loaded = _catalog;
    if (loaded != null) return Future.value(loaded);
    return _loading ??= _repository
        .loadCatalog()
        .then((catalog) => _catalog = catalog)
        .whenComplete(() => _loading = null);
  }
}
