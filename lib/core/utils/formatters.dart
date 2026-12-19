/// Small, dependency-free formatting helpers (no `intl` package needed).
abstract final class Fmt {
  static const List<String> _months = <String>[
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ];
  static const List<String> _days = <String>[
    'Mon',
    'Tue',
    'Wed',
    'Thu',
    'Fri',
    'Sat',
    'Sun',
  ];

  /// 125000 -> "125,000".
  static String number(int amount) => _group(amount);

  /// 125000 -> "Rs 125,000".
  static String money(int amount) => 'Rs ${_group(amount)}';

  /// "Sat, 6 Dec".
  static String date(DateTime d) =>
      '${_days[d.weekday - 1]}, ${d.day} ${_months[d.month - 1]}';

  /// "6 Dec 2026".
  static String dateLong(DateTime d) =>
      '${d.day} ${_months[d.month - 1]} ${d.year}';

  /// "7:30 PM".
  static String time(DateTime d) {
    final hour = d.hour % 12 == 0 ? 12 : d.hour % 12;
    final minute = d.minute.toString().padLeft(2, '0');
    return '$hour:$minute ${d.hour < 12 ? 'AM' : 'PM'}';
  }

  /// "Sat, 6 Dec · 7:30 PM".
  static String dateTime(DateTime d) => '${date(d)} · ${time(d)}';

  /// Friendly countdown: "3 days", "5 hours", "20 min", "Started".
  static String countdown(Duration d) {
    if (d.isNegative) return 'Started';
    if (d.inDays >= 2) return '${d.inDays} days';
    if (d.inDays == 1) return '1 day';
    if (d.inHours >= 1) return '${d.inHours} hr';
    if (d.inMinutes >= 1) return '${d.inMinutes} min';
    return 'Soon';
  }

  /// Initials for a team name: "Indus Lions" -> "IL".
  static String initials(String name) {
    final parts = name
        .trim()
        .split(RegExp(r'\s+'))
        .where((p) => p.isNotEmpty)
        .toList();
    if (parts.isEmpty) return '?';
    if (parts.length == 1) return parts.first.substring(0, 1).toUpperCase();
    return (parts.first.substring(0, 1) + parts[1].substring(0, 1))
        .toUpperCase();
  }

  static String _group(int n) {
    final s = n.abs().toString();
    final buffer = StringBuffer();
    for (var i = 0; i < s.length; i++) {
      if (i > 0 && (s.length - i) % 3 == 0) buffer.write(',');
      buffer.write(s[i]);
    }
    return n < 0 ? '-$buffer' : buffer.toString();
  }
}
