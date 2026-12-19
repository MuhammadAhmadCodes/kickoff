import 'package:flutter/foundation.dart';

import '../../../core/services/key_value_store.dart';
import '../../booking/domain/booking.dart';
import '../domain/reminder_rules.dart';
import '../domain/reminder_settings.dart';

/// Reminder preferences and the reminders the user already closed. Saved on
/// the device; reminders are shown inside the app.
class ReminderController extends ChangeNotifier {
  ReminderController(this._store) {
    _settings = ReminderSettings.fromJson(_store.readJson(settingsKey));
    final raw = _store.readJson(dismissedKey);
    if (raw is List) {
      _dismissed.addAll(raw.whereType<String>());
    }
  }

  static const String settingsKey = 'reminder_settings_v1';
  static const String dismissedKey = 'reminder_dismissed_v1';

  /// Old dismissals are dropped beyond this many, so storage cannot grow forever.
  static const int maxDismissed = 60;

  final KeyValueStore _store;
  late ReminderSettings _settings;
  final List<String> _dismissed = <String>[];

  ReminderSettings get settings => _settings;

  Future<void> setEnabled(bool enabled) =>
      _update(_settings.copyWith(enabled: enabled));

  Future<void> setLead(ReminderLead lead) =>
      _update(_settings.copyWith(lead: lead));

  Future<void> _update(ReminderSettings next) async {
    if (next == _settings) return;
    _settings = next;
    notifyListeners();
    await _store.writeJson(settingsKey, next.toJson());
  }

  /// Reminders to show now for [bookings].
  List<Reminder> due(Iterable<Booking> bookings, DateTime now) {
    return ReminderRules.due(
      bookings: bookings,
      now: now,
      settings: _settings,
      dismissed: _dismissed.toSet(),
    );
  }

  Future<void> dismiss(String key) async {
    if (_dismissed.contains(key)) return;
    _dismissed.add(key);
    if (_dismissed.length > maxDismissed) {
      _dismissed.removeRange(0, _dismissed.length - maxDismissed);
    }
    notifyListeners();
    await _store.writeJson(dismissedKey, _dismissed);
  }
}
