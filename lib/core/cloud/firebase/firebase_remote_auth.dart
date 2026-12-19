import 'package:firebase_auth/firebase_auth.dart';

import '../remote_auth.dart';

/// [RemoteAuth] on top of Firebase Authentication (email and password).
class FirebaseRemoteAuth implements RemoteAuth {
  FirebaseRemoteAuth([FirebaseAuth? auth])
    : _auth = auth ?? FirebaseAuth.instance;

  final FirebaseAuth _auth;

  static RemoteAccount? _account(User? user) {
    if (user == null) return null;
    return RemoteAccount(uid: user.uid, email: user.email ?? '');
  }

  @override
  RemoteAccount? get current => _account(_auth.currentUser);

  @override
  Future<RemoteAccount?> restore() async {
    // On the web the saved session loads a moment after start-up, so wait for
    // the first answer (at most a few seconds) instead of reading too early.
    final user = await _auth.authStateChanges().first.timeout(
      const Duration(seconds: 5),
      onTimeout: () => _auth.currentUser,
    );
    return _account(user);
  }

  Future<RemoteAccount> _run(Future<UserCredential> Function() action) async {
    try {
      final credential = await action();
      final account = _account(credential.user);
      if (account == null) throw const RemoteAuthException('unknown');
      return account;
    } on FirebaseAuthException catch (e) {
      throw RemoteAuthException(e.code);
    }
  }

  @override
  Future<RemoteAccount> createUser(String email, String password) {
    return _run(
      () => _auth.createUserWithEmailAndPassword(
        email: email,
        password: password,
      ),
    );
  }

  @override
  Future<RemoteAccount> signIn(String email, String password) {
    return _run(
      () => _auth.signInWithEmailAndPassword(email: email, password: password),
    );
  }

  @override
  Future<void> signOut() => _auth.signOut();
}
