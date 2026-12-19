/// Plain JSON-like data, the only kind of value the cloud layer stores.
typedef Json = Map<String, Object?>;

/// One stored document: its id (last part of the path) and its fields.
class RemoteDoc {
  const RemoteDoc(this.id, this.data);

  final String id;
  final Json data;
}

/// A deliberately small query: optionally one equality filter, optionally one
/// descending sort, optionally a limit. Using only these means Firestore never
/// asks for a custom index, so the database works straight after set-up.
class RemoteQuery {
  const RemoteQuery({
    this.whereField,
    this.equals,
    this.orderByDescending,
    this.limit,
  });

  final String? whereField;
  final Object? equals;
  final String? orderByDescending;
  final int? limit;
}

/// Thrown when the cloud cannot be reached or refuses an operation.
class RemoteStoreException implements Exception {
  const RemoteStoreException(this.message);

  final String message;

  @override
  String toString() => 'RemoteStoreException: $message';
}

/// Reads and writes inside one [RemoteStore.transaction]. All reads must come
/// before the first write (the same rule Firestore has).
abstract interface class RemoteTransaction {
  Future<Json?> get(String path);
  void set(String path, Json data);
  void delete(String path);
}

/// The cloud database, as the app sees it. Paths look like
/// `bookings/KO7H2K9P` (document) or `matches/m1/seats` (collection).
///
/// The real implementation talks to Cloud Firestore; the in-memory one is used
/// by the tests. Everything above this interface is identical for both.
abstract interface class RemoteStore {
  Future<Json?> get(String path);

  /// Writes a document. With [merge] only the given fields change.
  Future<void> set(String path, Json data, {bool merge = false});

  Future<void> delete(String path);

  Future<List<RemoteDoc>> list(
    String collection, {
    RemoteQuery query = const RemoteQuery(),
  });

  /// Emits the full result now and again after every change, for every user's
  /// device (this is what keeps seat maps and the leaderboard live).
  Stream<List<RemoteDoc>> watch(
    String collection, {
    RemoteQuery query = const RemoteQuery(),
  });

  /// Runs [body] atomically: either all its writes happen or none, and if
  /// another device changed a document it read, [body] runs again.
  Future<T> transaction<T>(Future<T> Function(RemoteTransaction tx) body);
}
