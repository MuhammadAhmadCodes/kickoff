import 'package:flutter/foundation.dart';

import '../data/auth_repository.dart';
import '../domain/app_user.dart';

enum AuthStatus { unknown, signedOut, signedIn }

/// Holds the signed-in user and the state of the current auth request.
class AuthController extends ChangeNotifier {
  AuthController(this._repository);

  final AuthRepository _repository;

  AuthStatus _status = AuthStatus.unknown;
  AppUser? _user;
  bool _busy = false;
  String? _error;

  AuthStatus get status => _status;
  AppUser? get user => _user;
  bool get isSignedIn => _status == AuthStatus.signedIn && _user != null;

  /// True while a request is running (drives the button's loading state).
  bool get busy => _busy;

  /// Message from the last failed request, if any.
  String? get error => _error;

  /// Loads the saved session. Call once at start-up.
  Future<void> restore() async {
    try {
      _user = await _repository.restoreSession();
    } on Object {
      _user = null;
    }
    _status = _user == null ? AuthStatus.signedOut : AuthStatus.signedIn;
    notifyListeners();
  }

  Future<bool> signIn({required String email, required String password}) {
    return _run(() => _repository.signIn(email: email, password: password));
  }

  Future<bool> signUp({
    required String name,
    required String email,
    required String phone,
    required String password,
  }) {
    return _run(
      () => _repository.signUp(
        name: name,
        email: email,
        phone: phone,
        password: password,
      ),
    );
  }

  Future<bool> updateProfile({required String name, required String phone}) {
    return _run(() => _repository.updateProfile(name: name, phone: phone));
  }

  Future<void> signOut() async {
    try {
      await _repository.signOut();
    } on Object {
      // Even if clearing storage fails, the user must be signed out locally.
    }
    _user = null;
    _error = null;
    _status = AuthStatus.signedOut;
    notifyListeners();
  }

  void clearError() {
    if (_error == null) return;
    _error = null;
    notifyListeners();
  }

  /// Runs a request once at a time and turns failures into a readable message.
  Future<bool> _run(Future<AppUser> Function() action) async {
    if (_busy) return false;
    _busy = true;
    _error = null;
    notifyListeners();
    try {
      _user = await action();
      _status = AuthStatus.signedIn;
      return true;
    } on AuthException catch (e) {
      _error = e.message;
      return false;
    } on Object {
      _error = 'Something went wrong. Please try again.';
      return false;
    } finally {
      _busy = false;
      notifyListeners();
    }
  }
}
