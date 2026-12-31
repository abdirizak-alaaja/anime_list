import 'dart:convert';

import 'package:firebase_database/firebase_database.dart';

import '../utils/json.dart';
import 'remote_collection.dart';

/// Stores each account's data in Realtime Database under
/// `users/{uid}/{collection}/{id}`.
class FirebaseCloudStore implements CloudStore {
  const FirebaseCloudStore(this._database);

  final FirebaseDatabase _database;

  @override
  RemoteCollection collection(String uid, String name) =>
      _FirebaseCollection(_database.ref('users/$uid/$name'));
}

class _FirebaseCollection implements RemoteCollection {
  const _FirebaseCollection(this._ref);

  final DatabaseReference _ref;

  @override
  Stream<Map<String, Json>> watch() => _ref.onValue.map((event) {
    // Read child by child: numeric ids would otherwise come back as a
    // sparse list rather than a map.
    final records = <String, Json>{};
    for (final child in event.snapshot.children) {
      final key = child.key;
      // Round-trip through JSON to turn the plugin's untyped nested maps
      // into ordinary `Map<String, dynamic>`s.
      final value = asJson(jsonDecode(jsonEncode(child.value)));
      if (key != null && value != null) records[key] = value;
    }
    return records;
  });

  @override
  Future<void> put(String id, Json value) => _ref.child(id).set(value);

  @override
  Future<void> delete(String id) => _ref.child(id).remove();
}
