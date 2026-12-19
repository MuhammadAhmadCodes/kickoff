import 'package:flutter/foundation.dart';

/// How long before kick-off a reminder appears.
enum ReminderLead {
  oneDay('1 day before', Duration(hours: 24)),
  threeHours('3 hours before', Duration(hours: 3)),
  oneHour('1 hour before', Duration(hours: 1));

  const ReminderLead(this.label, this.duration);

  final String label;
  final Duration duration;
}

@immutable
class ReminderSettings {
  const ReminderSettings({
    this.enabled = true,
    this.lead = ReminderLead.threeHours,
  });

  final bool enabled;
  final ReminderLead lead;

  ReminderSettings copyWith({bool? enabled, ReminderLead? lead}) {
    return ReminderSettings(
      enabled: enabled ?? this.enabled,
      lead: lead ?? this.lead,
    );
  }

  Map<String, Object?> toJson() => <String, Object?>{
    'enabled': enabled,
    'lead': lead.name,
  };

  /// Falls back to defaults for anything missing or damaged.
  static ReminderSettings fromJson(Object? json) {
    if (json is! Map) return const ReminderSettings();
    return ReminderSettings(
      enabled: json['enabled'] is bool ? json['enabled']! as bool : true,
      lead:
          ReminderLead.values.asNameMap()[json['lead']] ??
          ReminderLead.threeHours,
    );
  }

  @override
  bool operator ==(Object other) =>
      other is ReminderSettings &&
      other.enabled == enabled &&
      other.lead == lead;

  @override
  int get hashCode => Object.hash(enabled, lead);
}
