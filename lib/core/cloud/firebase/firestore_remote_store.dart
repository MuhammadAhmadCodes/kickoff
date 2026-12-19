import 'package:cloud_firestore/cloud_firestore.dart';

import '../remote_store.dart';

/// [RemoteStore] on top of Cloud Firestore. This file is only a thin
/// translation layer: all booking, seat and leaderboard rules live in the
/// repositories, which are tested against the in-memory store.
class FirestoreRemoteStore implements RemoteStore {
  FirestoreRemoteStore([FirebaseFirestore? firestore])
    : _db = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _db;

  static Json _json(Map<String, dynamic>? data) =>
      data == null ? <String, Object?>{} : Map<String, Object?>.from(data);

  RemoteStoreException _wrap(Object e) =>
      RemoteStoreException(e is FirebaseException ? (e.code) : '$e');

  @override
  Future<Json?> get(String path) async {
    try {
      final snap = await _db.doc(path).get();
      return snap.exists ? _json(snap.data()) : null;
    } on FirebaseException catch (e) {
      throw _wrap(e);
    }
  }

  @override
  Future<void> set(String path, Json data, {bool merge = false}) async {
    try {
      await _db.doc(path).set(data, SetOptions(merge: merge));
    } on FirebaseException catch (e) {
      throw _wrap(e);
    }
  }

  @override
  Future<void> delete(String path) async {
    try {
      await _db.doc(path).delete();
    } on FirebaseException catch (e) {
      throw _wrap(e);
    }
  }

  Query<Map<String, dynamic>> _query(String collection, RemoteQuery q) {
    Query<Map<String, dynamic>> query = _db.collection(collection);
    final field = q.whereField;
    if (field != null) query = query.where(field, isEqualTo: q.equals);
    final sort = q.orderByDescending;
    if (sort != null) query = query.orderBy(sort, descending: true);
    final limit = q.limit;
    if (limit != null) query = query.limit(limit);
    return query;
  }

  List<RemoteDoc> _docs(QuerySnapshot<Map<String, dynamic>> snapshot) {
    return <RemoteDoc>[
      for (final d in snapshot.docs) RemoteDoc(d.id, _json(d.data())),
    ];
  }

  @override
  Future<List<RemoteDoc>> list(
    String collection, {
    RemoteQuery query = const RemoteQuery(),
  }) async {
    try {
      return _docs(await _query(collection, query).get());
    } on FirebaseException catch (e) {
      throw _wrap(e);
    }
  }

  @override
  Stream<List<RemoteDoc>> watch(
    String collection, {
    RemoteQuery query = const RemoteQuery(),
  }) {
    return _query(collection, query).snapshots().map(_docs);
  }

  @override
  Future<T> transaction<T>(
    Future<T> Function(RemoteTransaction tx) body,
  ) async {
    try {
      return await _db.runTransaction<T>(
        (tx) => body(_FirestoreTransaction(_db, tx)),
        timeout: const Duration(seconds: 20),
      );
    } on FirebaseException catch (e) {
      throw _wrap(e);
    }
  }
}

class _FirestoreTransaction implements RemoteTransaction {
  _FirestoreTransaction(this._db, this._tx);

  final FirebaseFirestore _db;
  final Transaction _tx;

  @override
  Future<Json?> get(String path) async {
    final snap = await _tx.get(_db.doc(path));
    return snap.exists ? FirestoreRemoteStore._json(snap.data()) : null;
  }

  @override
  void set(String path, Json data) => _tx.set(_db.doc(path), data);

  @override
  void delete(String path) => _tx.delete(_db.doc(path));
}
