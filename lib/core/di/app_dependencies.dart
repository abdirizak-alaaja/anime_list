import '../../features/favorites/data/favorites_storage.dart';
import '../../features/favorites/repositories/favorites_repository.dart';
import '../../features/library/data/library_storage.dart';
import '../../features/library/repositories/library_repository.dart';
import '../auth/auth_service.dart';
import '../network/api_health.dart';
import '../network/jikan_api.dart';
import '../network/jikan_http_client.dart';
import '../settings/settings_controller.dart';
import '../storage/key_value_store.dart';
import '../sync/account_sync.dart';
import '../sync/remote_collection.dart';

/// Long-lived services shared across the app.
///
/// Built once at startup in `main.dart`, and replaced with fakes in tests.
class AppDependencies {
  AppDependencies({
    required this.store,
    JikanHttpClient? httpClient,
    AuthService? auth,
    CloudStore? cloud,
  }) : auth = auth ?? NoAuthService(),
       settings = SettingsController(store),
       library = LibraryRepository(LibraryStorage(store)),
       favorites = FavoritesRepository(FavoritesStorage(store)),
       _httpClient = httpClient ?? JikanHttpClient() {
    jikan = JikanApi(_httpClient);
    if (cloud != null) {
      _sync = AccountSync(
        auth: this.auth,
        cloud: cloud,
        store: store,
        library: library,
        favorites: favorites,
      );
    }
  }

  final KeyValueStore store;

  /// Who is signed in; a [NoAuthService] where accounts aren't available.
  final AuthService auth;
  AccountSync? _sync;
  final SettingsController settings;
  final LibraryRepository library;
  final FavoritesRepository favorites;
  final JikanHttpClient _httpClient;
  late final JikanApi jikan;

  /// Whether Jikan is currently reachable; drives the offline banner.
  ApiHealth get apiHealth => _httpClient.health;

  void dispose() {
    _sync?.dispose();
    auth.dispose();
    settings.dispose();
    library.dispose();
    favorites.dispose();
    _httpClient.close();
    apiHealth.dispose();
  }
}
