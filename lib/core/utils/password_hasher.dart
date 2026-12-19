import 'dart:convert';
import 'dart:math' as math;

import 'sha256.dart';

/// Salted, iterated password hashing for the on-device account store.
///
/// This protects the demo's local data. A real deployment should use a server
/// (for example Firebase Auth) that applies a purpose-built algorithm.
abstract final class PasswordHasher {
  static const int _rounds = 1500;

  /// Random 128-bit salt as hex.
  static String newSalt([math.Random? random]) {
    final r = random ?? math.Random.secure();
    return Sha256.toHex(List<int>.generate(16, (_) => r.nextInt(256)));
  }

  static String hash(String password, String salt) {
    final saltBytes = utf8.encode(salt);
    var digest = Sha256.hash(<int>[...saltBytes, ...utf8.encode(password)]);
    for (var i = 0; i < _rounds; i++) {
      digest = Sha256.hash(<int>[...digest, ...saltBytes]);
    }
    return Sha256.toHex(digest);
  }

  static bool verify(String password, String salt, String expectedHash) {
    return _constantTimeEquals(hash(password, salt), expectedHash);
  }

  static bool _constantTimeEquals(String a, String b) {
    if (a.length != b.length) return false;
    var diff = 0;
    for (var i = 0; i < a.length; i++) {
      diff |= a.codeUnitAt(i) ^ b.codeUnitAt(i);
    }
    return diff == 0;
  }
}
