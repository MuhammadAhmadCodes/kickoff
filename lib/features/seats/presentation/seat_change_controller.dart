import '../../matches/domain/ticket_tier.dart';
import '../domain/stadium_layout.dart';
import 'seat_selection_controller.dart';

/// Picks ONE new seat to replace [oldSeatId] of an existing booking.
///
/// It reuses the seat map and seat grid of the booking flow, with three
/// differences: only seats of the same ticket category can be chosen, the
/// seats the user already holds are drawn as "yours" (not "taken"), and
/// tapping another seat moves the choice instead of hitting a limit.
class SeatChangeController extends SeatSelectionController {
  SeatChangeController(
    super.match,
    super.inventory, {
    required this.oldSeatId,
    required Set<String> ownSeatIds,
  }) : _own = Set<String>.unmodifiable(ownSeatIds),
       _tier = StadiumLayout.parse(oldSeatId)?.stand.tier,
       super(maxSeats: 1);

  /// The seat that will be given up.
  final String oldSeatId;
  final Set<String> _own;
  final TicketTier? _tier;

  /// The only ticket category the new seat may be in.
  TicketTier? get tier => _tier;

  /// The chosen new seat, or `null`.
  String? get newSeatId => selectedIds.isEmpty ? null : selectedIds.first;

  @override
  Set<String> get ownSeatIds => _own;

  @override
  bool isStandLocked(String standId) {
    return StadiumLayout.standById(standId)?.tier != _tier;
  }

  @override
  SeatStatus statusOf(String seatId) {
    if (_own.contains(seatId)) return SeatStatus.mine;
    if (StadiumLayout.parse(seatId) case final ref?) {
      if (ref.stand.tier != _tier) return SeatStatus.booked;
    }
    return super.statusOf(seatId);
  }

  @override
  ToggleResult toggle(String seatId) {
    if (_own.contains(seatId)) return ToggleResult.unavailable;
    final status = statusOf(seatId);
    if (status == SeatStatus.selected) return super.toggle(seatId); // unpick
    if (status != SeatStatus.available) return ToggleResult.unavailable;
    clear(); // one seat only: the new tap replaces the old choice
    return super.toggle(seatId);
  }
}
