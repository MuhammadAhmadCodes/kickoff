import 'package:flutter_test/flutter_test.dart';
import 'package:kickoff/core/services/key_value_store.dart';
import 'package:kickoff/core/theme/theme_controller.dart';

void main() {
  group('InMemoryStore', () {
    test('stores, reads and removes strings', () async {
      final store = InMemoryStore();
      expect(store.getString('a'), isNull);
      await store.setString('a', '1');
      expect(store.getString('a'), equals('1'));
      await store.remove('a');
      expect(store.getString('a'), isNull);
    });
  });

  group('KeyValueStoreJson', () {
    test('round-trips JSON', () async {
      final store = InMemoryStore();
      await store.writeJson('k', <String, Object>{
        'n': 1,
        'l': <int>[1, 2],
      });
      expect(
        store.readJson('k'),
        equals(<String, Object>{
          'n': 1,
          'l': <int>[1, 2],
        }),
      );
    });
    test('returns null for corrupted data instead of throwing', () async {
      final store = InMemoryStore();
      await store.setString('k', '{not json');
      expect(store.readJson('k'), isNull);
    });
  });

  group('ThemeController', () {
    test('new installs start in dark mode', () {
      expect(ThemeController(InMemoryStore()).mode, equals(AppThemeMode.dark));
    });
    test('persists and restores the mode', () async {
      final store = InMemoryStore();
      final first = ThemeController(store);
      await first.setMode(AppThemeMode.light);
      expect(ThemeController(store).mode, equals(AppThemeMode.light));
      await first.setMode(AppThemeMode.system);
      expect(ThemeController(store).mode, equals(AppThemeMode.system));
    });
    test('notifies only when the mode changes', () async {
      final controller = ThemeController(InMemoryStore());
      var calls = 0;
      controller.addListener(() => calls++);
      await controller.setMode(AppThemeMode.light);
      await controller.setMode(AppThemeMode.light);
      expect(calls, equals(1));
    });
    test('ignores an unknown saved value', () async {
      final store = InMemoryStore();
      await store.setString('theme_mode', 'purple');
      expect(ThemeController(store).mode, equals(AppThemeMode.dark));
    });
  });
}
