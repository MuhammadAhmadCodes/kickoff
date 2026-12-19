import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../matches/domain/football_match.dart';
import '../../matches/domain/ticket_tier.dart';
import '../../matches/presentation/matches_controller.dart' show LoadState;
import '../data/seat_inventory.dart';
import '../domain/booking_draft.dart';
import '../domain/stadium_layout.dart';

/// [mine] is a seat the user already holds (shown only when changing a seat).
enum SeatStatus { available, booked, selected, mine }

enum ToggleResult { selected, deselected, unavailable, limitReached }

/// Holds the seats a user is picking for one match.
class SeatSelectionController extends ChangeNotifier {
  SeatSelectionController(this.match, this._inventory, {this.maxSeats = 6});

  final FootballMatch match;
  final SeatInventory _inventory;

  /// Most seats one booking can contain.
  final int maxSeats;

  LoadState _state = LoadState.idle;
  Set<String> _unavailable = const <String>{};
  Map<String, int> _unavailableByStand = const <String, int>{};
  final List<String> _selected = <String>[];
  bool _disposed = false;
  StreamSubscription<Set<String>>? _live;

  /// Called when seats this user had picked were taken by another fan while
  /// the map was open (only happens with a cloud database).
  void Function(List<String> seatIds)? onSeatsLost;

  LoadState get state => _state;

  /// Selected seat ids in the order they were picked.
  List<String> get selectedIds => List<String>.unmodifiable(_selected);
  int get selectedCount => _selected.length;
  bool get hasSelection => _selected.isNotEmpty;
  bool get isFull => _selected.length >= maxSeats;

  /// Total price of the selected seats in rupees.
  int get total {
    var sum = 0;
    for (final id in _selected) {
      final ref = StadiumLayout.parse(id);
      if (ref != null) sum += match.priceFor(ref.stand.tier);
    }
    return sum;
  }

  /// How many selected seats there are in each ticket category.
  Map<TicketTier, int> get countsByTier {
    final counts = <TicketTier, int>{};
    for (final id in _selected) {
      final ref = StadiumLayout.parse(id);
      if (ref != null) {
        counts.update(ref.stand.tier, (n) => n + 1, ifAbsent: () => 1);
      }
    }
    return counts;
  }

  int selectedIn(String standId) =>
      _selected.where((id) => id.startsWith('$standId:')).length;

  int availableIn(String standId) {
    final stand = StadiumLayout.standById(standId);
    if (stand == null) return 0;
    return stand.capacity - (_unavailableByStand[standId] ?? 0);
  }

  /// Seats the user already holds in this match. Empty while booking.
  Set<String> get ownSeatIds => const <String>{};

  /// Whether a whole stand is out of reach (for example another ticket
  /// category while changing a seat). Never the case while booking.
  bool isStandLocked(String standId) => false;

  SeatStatus statusOf(String seatId) {
    if (_selected.contains(seatId)) return SeatStatus.selected;
    if (_unavailable.contains(seatId)) return SeatStatus.booked;
    return SeatStatus.available;
  }

  /// Fetches which seats are taken. Selected seats that became taken are dropped.
  Future<void> load() async {
    if (_state == LoadState.idle || _state == LoadState.error) {
      _state = LoadState.loading;
      _notify();
    }
    try {
      _applyUnavailable(await _inventory.unavailableSeats(match));
      _state = LoadState.loaded;
    } on Object {
      if (_state != LoadState.loaded) _state = LoadState.error;
    }
    _notify();
  }

  /// Keeps the map up to date while it is open: whenever any fan books or
  /// frees a seat the map changes, and picked seats that were taken are
  /// removed (reported through [onSeatsLost]). Call once; [dispose] stops it.
  void startLive() {
    unawaited(_live?.cancel());
    _live = _inventory
        .watchUnavailable(match)
        .listen(
          (unavailable) {
            final before = List<String>.of(_selected);
            _applyUnavailable(unavailable);
            _state = LoadState.loaded;
            _notify();
            final lost = before.where((id) => !_selected.contains(id)).toList();
            if (lost.isNotEmpty && !_disposed) onSeatsLost?.call(lost);
          },
          onError: (Object _) {
            // Live updates are a bonus; the normal load still works.
          },
        );
  }

  /// Selects a free seat or unselects a selected one.
  ToggleResult toggle(String seatId) {
    if (StadiumLayout.parse(seatId) == null || _unavailable.contains(seatId)) {
      return ToggleResult.unavailable;
    }
    if (_selected.remove(seatId)) {
      _notify();
      return ToggleResult.deselected;
    }
    if (isFull) return ToggleResult.limitReached;
    _selected.add(seatId);
    _notify();
    return ToggleResult.selected;
  }

  void clear() {
    if (_selected.isEmpty) return;
    _selected.clear();
    _notify();
  }

  /// Re-checks the seats right before checkout. Returns the seat ids that
  /// were taken in the meantime (they are removed from the selection).
  /// An empty result means the selection is safe to continue with.
  Future<List<String>> prepareCheckout() async {
    final before = List<String>.of(_selected);
    await load();
    return before.where((id) => !_selected.contains(id)).toList();
  }

  /// The hand-off to checkout, or `null` while nothing is selected.
  BookingDraft? get draft {
    if (_selected.isEmpty) return null;
    return BookingDraft(match: match, seatIds: _selected, total: total);
  }

  void _applyUnavailable(Set<String> unavailable) {
    _unavailable = unavailable;
    final byStand = <String, int>{};
    for (final id in unavailable) {
      final ref = StadiumLayout.parse(id);
      if (ref != null) {
        byStand.update(ref.stand.id, (n) => n + 1, ifAbsent: () => 1);
      }
    }
    _unavailableByStand = byStand;
    _selected.removeWhere(unavailable.contains);
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    unawaited(_live?.cancel());
    super.dispose();
  }
}
