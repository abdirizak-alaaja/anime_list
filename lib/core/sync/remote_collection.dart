import '../utils/json.dart';

/// A set of JSON records in the cloud, keyed by id.
abstract interface class RemoteCollection {
  /// Emits the whole collection now and again after every change,
  /// including this device's own writes.
  Stream<Map<String, Json>> watch();

  Future<void> put(String id, Json value);

  Future<void> delete(String id);
}

/// Opens the collections belonging to one account.
abstract interface class CloudStore {
  /// The collection called [name] (e.g. `library`) owned by user [uid].
  RemoteCollection collection(String uid, String name);
}
