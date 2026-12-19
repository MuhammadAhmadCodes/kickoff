import '../../../core/cloud/remote_store.dart';
import '../domain/booking.dart';
import 'booking_repository.dart';

/// Bookings stored in the cloud database (`bookings/<bookingId>`), so a fan
/// sees their tickets on every phone they sign in on.
class CloudBookingRepository implements BookingRepository {
  CloudBookingRepository(this._store);

  final RemoteStore _store;

  static String path(String id) => 'bookings/$id';

  @override
  Future<void> save(Booking booking) {
    return _store.set(path(booking.id), booking.toJson());
  }

  @override
  Future<List<Booking>> listFor(String userId) async {
    final docs = await _store.list(
      'bookings',
      query: RemoteQuery(whereField: 'userId', equals: userId),
    );
    final result = <Booking>[];
    for (final d in docs) {
      final booking = Booking.tryFromJson(d.data);
      if (booking != null) result.add(booking);
    }
    result.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return result;
  }

  @override
  Future<Booking?> byId(String id) async {
    final data = await _store.get(path(id));
    return data == null ? null : Booking.tryFromJson(data);
  }
}
