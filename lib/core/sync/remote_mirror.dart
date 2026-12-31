import 'dart:async';

import '../utils/json.dart';
import 'remote_collection.dart';

/// Keeps a repository's in-memory entries in step with a [RemoteCollection].
///
/// While attached, the cloud is the source of truth: every snapshot replaces
/// [entries]. Local edits are sent with [put] and [delete] and come back
/// through the same snapshot stream.
class RemoteMirror<E> {
  RemoteMirror({
    required this.entries,
    required this.idOf,
    required this.encode,
    required this.decode,
    required this.onChanged,
  });

  /// The repository's own map, updated in place.
  final Map<int, E> entries;
  final int Function(E entry) idOf;
  final Json Function(E entry) encode;
  final E? Function(Json json) decode;

  /// Called after [entries] was replaced by a cloud snapshot.
  final void Function() onChanged;

  RemoteCollection? _remote;
  StreamSubscription<Map<String, Json>>? _subscription;

  bool get isAttached => _remote != null;

  /// Starts syncing with [remote].
  ///
  /// With [uploadLocal], entries that exist only on this device are pushed
  /// up when the first snapshot arrives (a guest's list joining their
  /// account). Otherwise the device simply takes what the cloud has.
  /// [onSynced] runs once that first snapshot has been applied.
  void attach(
    RemoteCollection remote, {
    required bool uploadLocal,
    void Function()? onSynced,
  }) {
    detach();
    _remote = remote;
    var first = true;
    _subscription = remote.watch().listen(
      (records) {
        final incoming = <int, E>{};
        for (final json in records.values) {
          final entry = decode(json);
          if (entry != null) incoming[idOf(entry)] = entry;
        }
        if (first && uploadLocal) {
          for (final entry in entries.values) {
            if (incoming.containsKey(idOf(entry))) continue;
            incoming[idOf(entry)] = entry;
            put(entry);
          }
        }
        entries
          ..clear()
          ..addAll(incoming);
        onChanged();
        if (first) {
          first = false;
          onSynced?.call();
        }
      },
      onError: (Object _) {
        // Offline or permission denied: keep working from the local copy.
      },
    );
  }

  void detach() {
    _subscription?.cancel();
    _subscription = null;
    _remote = null;
  }

  void put(E entry) => _send(_remote?.put('${idOf(entry)}', encode(entry)));

  void delete(int id) => _send(_remote?.delete('$id'));

  // Not awaited: a write only completes once the server acknowledges it,
  // which never happens while offline. The local copy is already updated.
  void _send(Future<void>? write) => write?.catchError((Object _) {});
}
