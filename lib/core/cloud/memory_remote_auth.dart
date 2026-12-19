import 'remote_auth.dart';

/// The "server side" of the in-memory sign-in service: all accounts. Share one
/// instance between several [MemoryRemoteAuth] phones.
class MemoryAuthServer {
  final Map<String, ({String uid, String password})> _accounts =
      <String, ({String uid, String password})>{};
  int _next = 1;
}

/// One phone's view of the in-memory sign-in service (its own saved session).
class MemoryRemoteAuth implements RemoteAuth {
  MemoryRemoteAuth([MemoryAuthServer? server])
    : server = server ?? MemoryAuthServer();

  final MemoryAuthServer server;
  RemoteAccount? _current;

  /// When true every call fails like a phone without internet.
  bool offline = false;

  static String _key(String email) => email.trim().toLowerCase();

  void _check() {
    if (offline) throw const RemoteAuthException('network-request-failed');
  }

  @override
  RemoteAccount? get current => _current;

  @override
  Future<RemoteAccount?> restore() async => _current;

  @override
  Future<RemoteAccount> createUser(String email, String password) async {
    _check();
    final key = _key(email);
    if (!key.contains('@')) throw const RemoteAuthException('invalid-email');
    if (password.length < 6) throw const RemoteAuthException('weak-password');
    if (server._accounts.containsKey(key)) {
      throw const RemoteAuthException('email-already-in-use');
    }
    final uid = 'uid${server._next++}';
    server._accounts[key] = (uid: uid, password: password);
    return _current = RemoteAccount(uid: uid, email: key);
  }

  @override
  Future<RemoteAccount> signIn(String email, String password) async {
    _check();
    final key = _key(email);
    final record = server._accounts[key];
    if (record == null) throw const RemoteAuthException('user-not-found');
    if (record.password != password) {
      throw const RemoteAuthException('wrong-password');
    }
    return _current = RemoteAccount(uid: record.uid, email: key);
  }

  @override
  Future<void> signOut() async {
    _current = null;
  }
}
