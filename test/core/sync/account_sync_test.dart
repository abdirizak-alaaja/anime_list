import 'dart:async';

import 'package:anime_list/core/auth/auth_service.dart';
import 'package:anime_list/core/storage/key_value_store.dart';
import 'package:anime_list/core/sync/account_sync.dart';
import 'package:anime_list/core/sync/remote_collection.dart';
import 'package:anime_list/core/utils/json.dart';
import 'package:anime_list/features/favorites/data/favorites_storage.dart';
import 'package:anime_list/features/favorites/repositories/favorites_repository.dart';
import 'package:anime_list/features/library/data/library_storage.dart';
import 'package:anime_list/features/library/models/watch_status.dart';
import 'package:anime_list/features/library/repositories/library_repository.dart';
import 'package:anime_list/shared/models/anime.dart';
import 'package:flutter_test/flutter_test.dart';

class FakeAuth extends AuthService {
  AppUser? _user;

  @override
  bool get isAvailable => true;

  @override
  bool get isReady => true;

  @override
  AppUser? get user => _user;

  void setUser(String? uid) {
    _user = uid == null ? null : AppUser(uid: uid);
    notifyListeners();
  }

  @override
  Future<void> signInWithGoogle() async => setUser('alice');

  @override
  Future<void> signOut() async => setUser(null);
}

/// In-memory stand-in for Realtime Database: like the real one, it emits
/// the current value to new listeners and again after every write.
class FakeCloud implements CloudStore {
  final Map<String, Map<String, Json>> data = {};
  final Map<String, StreamController<Map<String, Json>>> _controllers = {};

  Map<String, Json> records(String uid, String name) =>
      data.putIfAbsent('$uid/$name', () => {});

  @override
  RemoteCollection collection(String uid, String name) =>
      _FakeCollection(this, '$uid/$name');

  void _emit(String path) =>
      _controllers[path]?.add(Map.of(data.putIfAbsent(path, () => {})));
}

class _FakeCollection implements RemoteCollection {
  _FakeCollection(this._cloud, this._path);

  final FakeCloud _cloud;
  final String _path;

  @override
  Stream<Map<String, Json>> watch() {
    final controller = _cloud._controllers.putIfAbsent(
      _path,
      () => StreamController.broadcast(sync: true),
    );
    scheduleMicrotask(() => _cloud._emit(_path));
    return controller.stream;
  }

  @override
  Future<void> put(String id, Json value) async {
    _cloud.data.putIfAbsent(_path, () => {})[id] = value;
    _cloud._emit(_path);
  }

  @override
  Future<void> delete(String id) async {
    _cloud.data[_path]?.remove(id);
    _cloud._emit(_path);
  }
}

Anime anime(int id) => Anime.fromJson({'mal_id': id, 'title': 'Anime $id'})!;

void main() {
  late InMemoryKeyValueStore store;
  late FakeAuth auth;
  late FakeCloud cloud;
  late LibraryRepository library;
  late FavoritesRepository favorites;

  AccountSync start() => AccountSync(
    auth: auth,
    cloud: cloud,
    store: store,
    library: library,
    favorites: favorites,
  );

  setUp(() {
    store = InMemoryKeyValueStore();
    auth = FakeAuth();
    cloud = FakeCloud();
    library = LibraryRepository(LibraryStorage(store));
    favorites = FavoritesRepository(FavoritesStorage(store));
  });

  test('changes made while signed in are written to the cloud', () async {
    start();
    auth.setUser('alice');
    await pumpEventQueue();

    await library.add(anime(1), status: WatchStatus.watching);
    await favorites.add(anime(2));
    expect(cloud.records('alice', 'library').keys, ['1']);
    expect(cloud.records('alice', 'favorites').keys, ['2']);

    await library.setEpisodesWatched(1, 3);
    expect(cloud.records('alice', 'library')['1']!['episodes_watched'], 3);

    await library.remove(1);
    await favorites.remove(2);
    expect(cloud.records('alice', 'library'), isEmpty);
    expect(cloud.records('alice', 'favorites'), isEmpty);
  });

  test(
    'signing in loads the account and uploads what was on the device',
    () async {
      await library.add(anime(1));
      final other = LibraryRepository(LibraryStorage(InMemoryKeyValueStore()));
      await other.add(anime(2));
      cloud.records('alice', 'library')['2'] = other.entryFor(2)!.toJson();

      start();
      auth.setUser('alice');
      await pumpEventQueue();

      expect(library.entries.map((e) => e.malId), unorderedEquals([1, 2]));
      expect(
        cloud.records('alice', 'library').keys,
        unorderedEquals(['1', '2']),
      );
    },
  );

  test('a change from another device shows up here', () async {
    start();
    auth.setUser('alice');
    await pumpEventQueue();
    await library.add(anime(1));

    await cloud.collection('alice', 'library').delete('1');
    expect(library.contains(1), isFalse);
  });

  test(
    'signing out clears the device; the next account starts clean',
    () async {
      start();
      auth.setUser('alice');
      await pumpEventQueue();
      await library.add(anime(1));
      await favorites.add(anime(1));

      auth.setUser(null);
      expect(library.entries, isEmpty);
      expect(favorites.entries, isEmpty);

      auth.setUser('bob');
      await pumpEventQueue();
      await library.add(anime(5));
      expect(cloud.records('bob', 'library').keys, ['5']);
      expect(cloud.records('alice', 'library').keys, ['1']);

      auth.setUser('alice');
      await pumpEventQueue();
      expect(library.entries.map((e) => e.malId), [1]);
      expect(cloud.records('alice', 'library').keys, ['1']);
    },
  );

  test(
    'entries deleted elsewhere are not re-uploaded after a restart',
    () async {
      start();
      auth.setUser('alice');
      await pumpEventQueue();
      await library.add(anime(1));

      // Same device, later launch: local cache still has the entry, but it
      // was deleted from another device in the meantime.
      cloud.data['alice/library']!.clear();
      final relaunched = LibraryRepository(LibraryStorage(store));
      AccountSync(
        auth: auth,
        cloud: cloud,
        store: store,
        library: relaunched,
        favorites: favorites,
      );
      await pumpEventQueue();

      expect(relaunched.entries, isEmpty);
      expect(cloud.records('alice', 'library'), isEmpty);
    },
  );
}
