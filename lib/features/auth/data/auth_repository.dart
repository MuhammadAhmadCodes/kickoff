import '../domain/app_user.dart';

/// A problem the user can understand and fix (wrong password, email taken...).
class AuthException implements Exception {
  const AuthException(this.message);

  final String message;

  @override
  String toString() => 'AuthException: $message';
}

/// Account operations. The app only depends on this interface, so the local
/// implementation can be replaced with Firebase Auth without touching the UI.
abstract interface class AuthRepository {
  /// The signed-in user from the previous run, if any.
  Future<AppUser?> restoreSession();

  Future<AppUser> signUp({
    required String name,
    required String email,
    required String phone,
    required String password,
  });

  Future<AppUser> signIn({required String email, required String password});

  Future<AppUser> updateProfile({required String name, required String phone});

  Future<void> signOut();
}
