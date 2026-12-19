/// An account known to the cloud sign-in service.
class RemoteAccount {
  const RemoteAccount({required this.uid, required this.email});

  final String uid;
  final String email;
}

/// A sign-in failure with the service's error [code], for example
/// `email-already-in-use` or `wrong-password` (Firebase Auth's own codes).
class RemoteAuthException implements Exception {
  const RemoteAuthException(this.code);

  final String code;

  @override
  String toString() => 'RemoteAuthException($code)';
}

/// Email and password sign-in, as the app sees it. The real implementation is
/// Firebase Auth; the in-memory one is used by the tests.
abstract interface class RemoteAuth {
  /// The account signed in on this device, waiting for the saved session to
  /// load first. `null` if nobody is signed in.
  Future<RemoteAccount?> restore();

  /// The signed-in account right now (no waiting).
  RemoteAccount? get current;

  Future<RemoteAccount> createUser(String email, String password);

  Future<RemoteAccount> signIn(String email, String password);

  Future<void> signOut();
}
