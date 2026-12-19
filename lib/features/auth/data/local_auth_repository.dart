import '../../../core/services/key_value_store.dart';
import '../../../core/utils/password_hasher.dart';
import '../../../core/utils/validators.dart';
import '../domain/app_user.dart';
import 'auth_repository.dart';

/// Accounts stored on the device. Passwords are salted and hashed, never kept
/// in plain text. [latency] simulates a network call so loading states are real.
class LocalAuthRepository implements AuthRepository {
  LocalAuthRepository(this._store, {this.latency = Duration.zero});

  static const String usersKey = 'auth_users_v1';
  static const String sessionKey = 'auth_session_v1';

  final KeyValueStore _store;
  final Duration latency;
  int _counter = 0;

  static String _normalize(String email) => email.trim().toLowerCase();

  Future<void> _wait() async {
    if (latency > Duration.zero) await Future<void>.delayed(latency);
  }

  /// All stored account records keyed by normalised email. Damaged records
  /// are ignored instead of crashing the app.
  Map<String, Map<String, Object?>> _loadUsers() {
    final raw = _store.readJson(usersKey);
    final users = <String, Map<String, Object?>>{};
    if (raw is! Map) return users;
    raw.forEach((key, value) {
      if (key is String && value is Map) {
        users[key] = Map<String, Object?>.from(value);
      }
    });
    return users;
  }

  Future<void> _saveUsers(Map<String, Map<String, Object?>> users) {
    return _store.writeJson(usersKey, users);
  }

  AppUser? _userFrom(Map<String, Object?>? record) =>
      AppUser.tryFromJson(record);

  @override
  Future<AppUser?> restoreSession() async {
    final email = _store.getString(sessionKey);
    if (email == null) return null;
    final user = _userFrom(_loadUsers()[email]);
    if (user == null) {
      await _store.remove(sessionKey);
    }
    return user;
  }

  @override
  Future<AppUser> signUp({
    required String name,
    required String email,
    required String phone,
    required String password,
  }) async {
    await _wait();
    final key = _normalize(email);
    if (Validators.name(name) != null ||
        Validators.email(key) != null ||
        Validators.phone(phone) != null ||
        Validators.password(password) != null) {
      throw const AuthException('Please check your details and try again.');
    }
    final users = _loadUsers();
    if (users.containsKey(key)) {
      throw const AuthException('An account with this email already exists.');
    }

    final salt = PasswordHasher.newSalt();
    final user = AppUser(
      id: '${DateTime.now().microsecondsSinceEpoch}-${_counter++}',
      name: name.trim(),
      email: key,
      phone: phone.trim(),
      createdAt: DateTime.now(),
    );
    users[key] = <String, Object?>{
      ...user.toJson(),
      'salt': salt,
      'hash': PasswordHasher.hash(password, salt),
    };
    await _saveUsers(users);
    await _store.setString(sessionKey, key);
    return user;
  }

  @override
  Future<AppUser> signIn({
    required String email,
    required String password,
  }) async {
    await _wait();
    final key = _normalize(email);
    final record = _loadUsers()[key];
    final salt = record?['salt'];
    final hash = record?['hash'];
    final user = _userFrom(record);
    // One message for both "no such account" and "wrong password" so the
    // form does not reveal which emails are registered.
    const failure = AuthException('Incorrect email or password.');
    if (user == null || salt is! String || hash is! String) throw failure;
    if (!PasswordHasher.verify(password, salt, hash)) throw failure;

    await _store.setString(sessionKey, key);
    return user;
  }

  @override
  Future<AppUser> updateProfile({
    required String name,
    required String phone,
  }) async {
    await _wait();
    final key = _store.getString(sessionKey);
    final users = _loadUsers();
    final record = key == null ? null : users[key];
    final current = _userFrom(record);
    if (key == null || record == null || current == null) {
      throw const AuthException('Please sign in again.');
    }
    if (Validators.name(name) != null || Validators.phone(phone) != null) {
      throw const AuthException('Please check your details and try again.');
    }
    final updated = current.copyWith(name: name.trim(), phone: phone.trim());
    users[key] = <String, Object?>{...record, ...updated.toJson()};
    await _saveUsers(users);
    return updated;
  }

  @override
  Future<void> signOut() => _store.remove(sessionKey);
}
