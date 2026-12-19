import 'dart:convert';

/// Tiny persistence interface. The app talks to this, never to a plugin
/// directly, so storage can be swapped (SharedPreferences, Firebase, tests).
abstract interface class KeyValueStore {
  String? getString(String key);
  Future<void> setString(String key, String value);
  Future<void> remove(String key);
}

/// Volatile store used by unit tests and as a fallback if the real store fails.
class InMemoryStore implements KeyValueStore {
  final Map<String, String> _data = <String, String>{};

  @override
  String? getString(String key) => _data[key];

  @override
  Future<void> setString(String key, String value) async {
    _data[key] = value;
  }

  @override
  Future<void> remove(String key) async {
    _data.remove(key);
  }
}

/// JSON helpers so repositories never repeat encode/decode and error handling.
extension KeyValueStoreJson on KeyValueStore {
  /// Reads a JSON value. A missing or corrupted entry returns `null`
  /// instead of crashing the app.
  Object? readJson(String key) {
    final raw = getString(key);
    if (raw == null) return null;
    try {
      return jsonDecode(raw);
    } on FormatException {
      return null;
    }
  }

  Future<void> writeJson(String key, Object value) {
    return setString(key, jsonEncode(value));
  }
}
