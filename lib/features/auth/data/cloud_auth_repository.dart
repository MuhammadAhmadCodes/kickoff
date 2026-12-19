import '../../../core/cloud/remote_auth.dart';
import '../../../core/cloud/remote_store.dart';
import '../../../core/utils/validators.dart';
import '../domain/app_user.dart';
import 'auth_repository.dart';

/// Accounts in the cloud: the sign-in service holds the email and password
/// (the app never sees or stores the password), and the profile (name, phone)
/// is a document `users/<uid>`.
class CloudAuthRepository implements AuthRepository {
  CloudAuthRepository(this._auth, this._store);

  final RemoteAuth _auth;
  final RemoteStore _store;

  static String profilePath(String uid) => 'users/$uid';

  /// Turns the service's error codes into messages a fan can act on.
  static AuthException messageFor(
    RemoteAuthException e, {
    required bool signUp,
  }) {
    switch (e.code) {
      case 'email-already-in-use':
        return const AuthException(
          'An account with this email already exists.',
        );
      case 'weak-password':
        return const AuthException('Please choose a stronger password.');
      case 'network-request-failed':
        return const AuthException('No internet connection. Please try again.');
      case 'too-many-requests':
        return const AuthException(
          'Too many attempts. Please wait a moment and try again.',
        );
      case 'user-disabled':
        return const AuthException('This account has been disabled.');
      case 'invalid-email':
        return signUp
            ? const AuthException('Please enter a valid email address.')
            : const AuthException('Incorrect email or password.');
      default:
        // Same text for "no such account" and "wrong password", so the form
        // does not reveal which emails are registered.
        return signUp
            ? const AuthException(
                'Could not create the account. Please try again.',
              )
            : const AuthException('Incorrect email or password.');
    }
  }

  static String _nameFromEmail(String email) {
    final local = email.split('@').first;
    return local.isEmpty ? 'Fan' : local;
  }

  /// The profile of [account]; made from the email if it was never saved.
  Future<AppUser> _profileOf(RemoteAccount account) async {
    Json? data;
    try {
      data = await _store.get(profilePath(account.uid));
    } on RemoteStoreException {
      data = null; // offline: still let the fan in
    }
    final saved = AppUser.tryFromJson(data);
    if (saved != null) return saved;
    final user = AppUser(
      id: account.uid,
      name: _nameFromEmail(account.email),
      email: account.email,
      phone: '',
      createdAt: DateTime.now(),
    );
    try {
      await _store.set(profilePath(account.uid), user.toJson());
    } on Object {
      // Best effort: it is written again on the next sign-in.
    }
    return user;
  }

  @override
  Future<AppUser?> restoreSession() async {
    final account = await _auth.restore();
    if (account == null) return null;
    return _profileOf(account);
  }

  @override
  Future<AppUser> signUp({
    required String name,
    required String email,
    required String phone,
    required String password,
  }) async {
    final cleanEmail = email.trim().toLowerCase();
    if (Validators.name(name) != null ||
        Validators.email(cleanEmail) != null ||
        Validators.phone(phone) != null ||
        Validators.password(password) != null) {
      throw const AuthException('Please check your details and try again.');
    }
    final RemoteAccount account;
    try {
      account = await _auth.createUser(cleanEmail, password);
    } on RemoteAuthException catch (e) {
      throw messageFor(e, signUp: true);
    }
    final user = AppUser(
      id: account.uid,
      name: name.trim(),
      email: account.email,
      phone: phone.trim(),
      createdAt: DateTime.now(),
    );
    try {
      await _store.set(profilePath(account.uid), user.toJson());
    } on Object {
      // The account exists; the profile is rebuilt from the email next time.
    }
    return user;
  }

  @override
  Future<AppUser> signIn({
    required String email,
    required String password,
  }) async {
    final RemoteAccount account;
    try {
      account = await _auth.signIn(email.trim().toLowerCase(), password);
    } on RemoteAuthException catch (e) {
      throw messageFor(e, signUp: false);
    }
    return _profileOf(account);
  }

  @override
  Future<AppUser> updateProfile({
    required String name,
    required String phone,
  }) async {
    final account = _auth.current;
    if (account == null) throw const AuthException('Please sign in again.');
    if (Validators.name(name) != null || Validators.phone(phone) != null) {
      throw const AuthException('Please check your details and try again.');
    }
    final current = await _profileOf(account);
    final updated = current.copyWith(name: name.trim(), phone: phone.trim());
    await _store.set(profilePath(account.uid), updated.toJson());
    return updated;
  }

  @override
  Future<void> signOut() => _auth.signOut();
}
