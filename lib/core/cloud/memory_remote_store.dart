import 'dart:async';
import 'dart:convert';

import 'remote_store.dart';

/// A complete in-memory stand-in for the cloud database. One instance is "the
/// server": give the same instance to several simulated phones and they see
/// each other's changes, exactly like with Firestore. Used by tests and demos.
class MemoryRemoteStore implements RemoteStore {
  MemoryRemoteStore({this.latency = Duration.zero});

  final Duration latency;

  /// When true every call fails like a phone without internet.
  bool offline = false;

  /// When true reads work but writes fail (for rollback tests).
  bool failWrites = false;

  /// Number of write operations that went through (for assertions).
  int writes = 0;

  /// Number of write attempts so far, failed ones included.
  int writeAttempts = 0;

  /// Write attempts (by their number in [writeAttempts]) that must fail once,
  /// to simulate a connection that drops for a moment.
  final Set<int> failAttempts = <int>{};

  final Map<String, Json> _docs = <String, Json>{};
  final StreamController<void> _changes = StreamController<void>.broadcast();
  Future<void> _queue = Future<void>.value();

  static Json _copy(Json data) =>
      (jsonDecode(jsonEncode(data)) as Map<String, dynamic>)
          .cast<String, Object?>();

  Future<void> _gate({bool write = false}) async {
    if (latency > Duration.zero) await Future<void>.delayed(latency);
    if (offline) throw const RemoteStoreException('offline');
    if (write) {
      writeAttempts++;
      if (failWrites || failAttempts.remove(writeAttempts)) {
        throw const RemoteStoreException('write failed');
      }
    }
  }

  Future<T> _serial<T>(Future<T> Function() op) {
    final result = _queue.then((_) => op());
    _queue = result.then<void>((_) {}, onError: (Object _) {});
    return result;
  }

  @override
  Future<Json?> get(String path) async {
    await _gate();
    final doc = _docs[path];
    return doc == null ? null : _copy(doc);
  }

  @override
  Future<void> set(String path, Json data, {bool merge = false}) {
    return _serial(() async {
      await _gate(write: true);
      final base = merge ? (_docs[path] ?? const <String, Object?>{}) : null;
      _docs[path] = _copy(<String, Object?>{...?base, ...data});
      writes++;
      _changes.add(null);
    });
  }

  @override
  Future<void> delete(String path) {
    return _serial(() async {
      await _gate(write: true);
      if (_docs.remove(path) != null) {
        writes++;
        _changes.add(null);
      }
    });
  }

  List<RemoteDoc> _snapshot(String collection, RemoteQuery query) {
    final prefix = '$collection/';
    var docs = <RemoteDoc>[
      for (final e in _docs.entries)
        if (e.key.startsWith(prefix) &&
            !e.key.substring(prefix.length).contains('/'))
          RemoteDoc(e.key.substring(prefix.length), _copy(e.value)),
    ];
    final field = query.whereField;
    if (field != null) {
      docs = docs.where((d) => d.data[field] == query.equals).toList();
    }
    final sortField = query.orderByDescending;
    if (sortField != null) {
      docs.sort((a, b) {
        final x = a.data[sortField];
        final y = b.data[sortField];
        if (x is num && y is num) return y.compareTo(x);
        return 0;
      });
    }
    final limit = query.limit;
    if (limit != null && docs.length > limit) docs = docs.sublist(0, limit);
    return docs;
  }

  @override
  Future<List<RemoteDoc>> list(
    String collection, {
    RemoteQuery query = const RemoteQuery(),
  }) async {
    await _gate();
    return _snapshot(collection, query);
  }

  @override
  Stream<List<RemoteDoc>> watch(
    String collection, {
    RemoteQuery query = const RemoteQuery(),
  }) {
    final controller = StreamController<List<RemoteDoc>>();
    StreamSubscription<void>? sub;
    controller.onListen = () {
      if (offline) {
        controller.addError(const RemoteStoreException('offline'));
        return;
      }
      controller.add(_snapshot(collection, query));
      sub = _changes.stream.listen((_) {
        if (!controller.isClosed) controller.add(_snapshot(collection, query));
      });
    };
    controller.onCancel = () async {
      await sub?.cancel();
    };
    return controller.stream;
  }

  @override
  Future<T> transaction<T>(Future<T> Function(RemoteTransaction tx) body) {
    return _serial(() async {
      await _gate();
      final tx = _MemoryTransaction(this);
      final result = await body(tx);
      if (tx.pending.isNotEmpty) {
        await _gate(write: true);
        for (final op in tx.pending) {
          if (op.data == null) {
            _docs.remove(op.path);
          } else {
            _docs[op.path] = op.data!;
          }
          writes++;
        }
        _changes.add(null);
      }
      return result;
    });
  }
}

class _PendingWrite {
  _PendingWrite(this.path, this.data);

  final String path;
  final Json? data; // null = delete
}

class _MemoryTransaction implements RemoteTransaction {
  _MemoryTransaction(this._store);

  final MemoryRemoteStore _store;
  final List<_PendingWrite> pending = <_PendingWrite>[];

  @override
  Future<Json?> get(String path) async {
    if (pending.isNotEmpty) {
      throw StateError('Transactions must read before they write.');
    }
    final doc = _store._docs[path];
    return doc == null ? null : MemoryRemoteStore._copy(doc);
  }

  @override
  void set(String path, Json data) =>
      pending.add(_PendingWrite(path, MemoryRemoteStore._copy(data)));

  @override
  void delete(String path) => pending.add(_PendingWrite(path, null));
}
