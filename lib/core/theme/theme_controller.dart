import 'package:flutter/foundation.dart';

import '../services/key_value_store.dart';

/// The user's chosen appearance. New installs start in dark mode.
/// Kept as our own enum so the logic stays
/// free of UI imports and easy to test; `app.dart` maps it to Flutter's ThemeMode.
enum AppThemeMode { system, light, dark }

/// Holds and persists the selected theme.
class ThemeController extends ChangeNotifier {
  ThemeController(this._store) {
    final saved = _store.getString(_key);
    _mode = AppThemeMode.values.firstWhere(
      (m) => m.name == saved,
      orElse: () => AppThemeMode.dark,
    );
  }

  static const String _key = 'theme_mode';

  final KeyValueStore _store;
  AppThemeMode _mode = AppThemeMode.dark;

  AppThemeMode get mode => _mode;

  Future<void> setMode(AppThemeMode mode) async {
    if (mode == _mode) return;
    _mode = mode;
    notifyListeners();
    await _store.setString(_key, mode.name);
  }
}
