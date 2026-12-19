import 'football_match.dart';

enum DateFilter {
  any('Any date'),
  thisWeek('Next 7 days'),
  thisMonth('Next 30 days');

  const DateFilter(this.label);
  final String label;
}

enum PriceFilter {
  any('Any price', null),
  budget('Up to Rs 2,000', 2000),
  mid('Up to Rs 2,500', 2500);

  const PriceFilter(this.label, this.maxStartingPrice);
  final String label;

  /// Highest "From" price allowed, or `null` for no limit.
  final int? maxStartingPrice;
}

/// Matches that have not started yet and satisfy every filter, soonest first.
///
/// [query] may have several words; every word must appear in the team names,
/// competition or venue (case-insensitive).
List<FootballMatch> filterMatches(
  List<FootballMatch> matches, {
  required DateTime now,
  String query = '',
  DateFilter dateFilter = DateFilter.any,
  PriceFilter priceFilter = PriceFilter.any,
  String? teamId,
}) {
  final words = query
      .toLowerCase()
      .split(RegExp(r'\s+'))
      .where((w) => w.isNotEmpty)
      .toList();

  bool matchesQuery(FootballMatch m) {
    if (words.isEmpty) return true;
    final haystack = '${m.home.name} ${m.away.name} ${m.competition} ${m.venue}'
        .toLowerCase();
    return words.every(haystack.contains);
  }

  bool matchesDate(FootballMatch m) {
    switch (dateFilter) {
      case DateFilter.any:
        return true;
      case DateFilter.thisWeek:
        return m.kickoff.isBefore(now.add(const Duration(days: 7)));
      case DateFilter.thisMonth:
        return m.kickoff.isBefore(now.add(const Duration(days: 30)));
    }
  }

  bool matchesPrice(FootballMatch m) {
    final limit = priceFilter.maxStartingPrice;
    return limit == null || m.startingPrice <= limit;
  }

  final result =
      matches
          .where(
            (m) =>
                !m.hasStarted(now) &&
                matchesQuery(m) &&
                matchesDate(m) &&
                matchesPrice(m) &&
                (teamId == null || m.involves(teamId)),
          )
          .toList()
        ..sort((a, b) => a.kickoff.compareTo(b.kickoff));
  return result;
}
