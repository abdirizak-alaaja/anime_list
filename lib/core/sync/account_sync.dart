import '../../features/favorites/repositories/favorites_repository.dart';
import '../../features/library/repositories/library_repository.dart';
import '../auth/auth_service.dart';
import '../storage/key_value_store.dart';
import 'remote_collection.dart';

/// Connects the local repositories to the signed-in user's cloud data.
///
/// - Guest: everything stays on the device, as before.
/// - Signing in: the guest's entries are uploaded and merged with the
///   account's, then the two stay in sync.
/// - Signing out: the device's copy is cleared, so the next person to use
///   it doesn't see (or inherit) the previous account's list.
class AccountSync {
  AccountSync({
    required this.auth,
    required this.cloud,
    required this.store,
    required this.library,
    required this.favorites,
  }) {
    auth.addListener(_onAuthChanged);
    _onAuthChanged();
  }

  final AuthService auth;
  final CloudStore cloud;
  final KeyValueStore store;
  final LibraryRepository library;
  final FavoritesRepository favorites;

  static const _libraryOwnerKey = 'sync.owner.library';
  static const _favoritesOwnerKey = 'sync.owner.favorites';

  bool _started = false;
  String? _uid;

  void _onAuthChanged() {
    // Wait for the saved session to be restored; a `null` user before
    // that doesn't mean "signed out".
    if (!auth.isReady) return;
    final uid = auth.user?.uid;
    if (_started && uid == _uid) return;
    _started = true;
    _uid = uid;

    if (uid == null) {
      _signedOut();
    } else {
      _signedIn(uid);
    }
  }

  void _signedIn(String uid) {
    // The owner key records whose data the local copy mirrors. No owner
    // means it's a guest's list, which should be kept and uploaded.
    final libraryOwner = store.getString(_libraryOwnerKey);
    if (libraryOwner != null && libraryOwner != uid) library.clearLocal();
    library.attachRemote(
      cloud.collection(uid, 'library'),
      uploadLocal: libraryOwner == null,
      onSynced: () => store.setString(_libraryOwnerKey, uid),
    );

    final favoritesOwner = store.getString(_favoritesOwnerKey);
    if (favoritesOwner != null && favoritesOwner != uid) {
      favorites.clearLocal();
    }
    favorites.attachRemote(
      cloud.collection(uid, 'favorites'),
      uploadLocal: favoritesOwner == null,
      onSynced: () => store.setString(_favoritesOwnerKey, uid),
    );
  }

  void _signedOut() {
    library.detachRemote();
    favorites.detachRemote();
    if (store.getString(_libraryOwnerKey) != null) {
      library.clearLocal();
      store.remove(_libraryOwnerKey);
    }
    if (store.getString(_favoritesOwnerKey) != null) {
      favorites.clearLocal();
      store.remove(_favoritesOwnerKey);
    }
  }

  void dispose() {
    auth.removeListener(_onAuthChanged);
    library.detachRemote();
    favorites.detachRemote();
  }
}
