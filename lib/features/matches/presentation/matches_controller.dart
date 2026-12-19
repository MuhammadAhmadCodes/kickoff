import 'package:flutter/foundation.dart';

import '../data/match_repository.dart';
import '../domain/football_match.dart';
import '../domain/match_filters.dart';
import '../domain/team.dart';

enum LoadState { idle, loading, loaded, error }

/// Loads fixtures and applies the search text and filters.
class MatchesController extends ChangeNotifier {
  MatchesController(this._repository, {DateTime Function()? now})
    : _now = now ?? DateTime.now;

  final MatchRepository _repository;
  final DateTime Function() _now;

  List<FootballMatch> _all = const <FootballMatch>[];
  List<FootballMatch> _visible = const <FootballMatch>[];
  LoadState _state = LoadState.idle;
  String? _error;
  bool _loading = false;

  String _query = '';
  DateFilter _dateFilter = DateFilter.any;
  PriceFilter _priceFilter = PriceFilter.any;
  String? _teamId;

  LoadState get state => _state;
  String? get error => _error;
  String get query => _query;
  DateFilter get dateFilter => _dateFilter;
  PriceFilter get priceFilter => _priceFilter;
  String? get teamId => _teamId;

  /// Current time as seen by the screens, so countdowns and tests agree.
  DateTime get now => _now();

  /// Upcoming matches that pass the current search and filters.
  List<FootballMatch> get visible => _visible;

  /// Number of active filters (the search text is not counted).
  int get activeFilterCount {
    var count = 0;
    if (_dateFilter != DateFilter.any) count++;
    if (_priceFilter != PriceFilter.any) count++;
    if (_teamId != null) count++;
    return count;
  }

  bool get hasActiveSearchOrFilter =>
      activeFilterCount > 0 || _query.trim().isNotEmpty;

  /// Teams appearing in the fixtures, sorted by name.
  List<Team> get teams {
    final byId = <String, Team>{
      for (final m in _all) ...<String, Team>{
        m.home.id: m.home,
        m.away.id: m.away,
      },
    };
    return byId.values.toList()..sort((a, b) => a.name.compareTo(b.name));
  }

  /// Up to three upcoming featured matches, regardless of filters.
  List<FootballMatch> get featured {
    final upcoming = filterMatches(_all, now: now).where((m) => m.featured);
    return upcoming.take(3).toList();
  }

  FootballMatch? byId(String id) {
    for (final m in _all) {
      if (m.id == id) return m;
    }
    return null;
  }

  /// Loads (or refreshes) the fixtures. Keeps showing old data if a refresh fails.
  Future<void> load() async {
    if (_loading) return;
    _loading = true;
    if (_all.isEmpty) {
      _state = LoadState.loading;
      _error = null;
      notifyListeners();
    }
    try {
      _all = await _repository.fetchMatches();
      _state = LoadState.loaded;
      _error = null;
      _recompute();
    } on Object {
      if (_all.isEmpty) {
        _state = LoadState.error;
        _error = 'Could not load matches. Check your connection and try again.';
      }
    } finally {
      _loading = false;
      notifyListeners();
    }
  }

  void setQuery(String value) {
    if (value == _query) return;
    _query = value;
    _recompute();
    notifyListeners();
  }

  void setDateFilter(DateFilter value) {
    if (value == _dateFilter) return;
    _dateFilter = value;
    _recompute();
    notifyListeners();
  }

  void setPriceFilter(PriceFilter value) {
    if (value == _priceFilter) return;
    _priceFilter = value;
    _recompute();
    notifyListeners();
  }

  /// Pass `null` to show every team.
  void setTeam(String? value) {
    if (value == _teamId) return;
    _teamId = value;
    _recompute();
    notifyListeners();
  }

  void clearFilters() {
    _dateFilter = DateFilter.any;
    _priceFilter = PriceFilter.any;
    _teamId = null;
    _query = '';
    _recompute();
    notifyListeners();
  }

  void _recompute() {
    _visible = filterMatches(
      _all,
      now: now,
      query: _query,
      dateFilter: _dateFilter,
      priceFilter: _priceFilter,
      teamId: _teamId,
    );
  }
}
