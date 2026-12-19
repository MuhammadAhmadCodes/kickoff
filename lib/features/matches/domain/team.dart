import 'package:flutter/foundation.dart';

import '../../../core/utils/formatters.dart';

@immutable
class Team {
  const Team({required this.id, required this.name, required this.colorValue});

  final String id;
  final String name;

  /// Crest colour as 0xAARRGGBB.
  final int colorValue;

  String get initials => Fmt.initials(name);

  Map<String, Object?> toJson() => <String, Object?>{
    'id': id,
    'name': name,
    'color': colorValue,
  };

  /// Returns `null` instead of throwing when the data is damaged.
  static Team? tryFromJson(Object? json) {
    if (json is! Map) return null;
    final id = json['id'];
    final name = json['name'];
    final color = json['color'];
    if (id is! String || name is! String || color is! int) return null;
    return Team(id: id, name: name, colorValue: color);
  }

  @override
  bool operator ==(Object other) => other is Team && other.id == id;

  @override
  int get hashCode => id.hashCode;
}
