import 'dart:convert';

import '../../../core/utils/sha256.dart';
import '../../seats/domain/stadium_layout.dart';

/// The text inside a ticket's QR code: one code per seat.
///
/// Format: `KO1:<booking>:<stand>:<row>:<seat>:<check>`. The check is part of a
/// SHA-256 hash, so a typo or a made-up seat is rejected when scanning. This
/// is a demo of the idea: without a secret key on a server it is not
/// protection against forgery.
abstract final class TicketCode {
  static const String prefix = 'KO1';

  static String encode(String bookingId, String seatId) {
    return '$prefix:$bookingId:$seatId:${_check(bookingId, seatId)}';
  }

  /// Returns the booking and seat inside a scanned [code], or `null` if the
  /// code is not a valid KickOff ticket.
  static ({String bookingId, String seatId})? decode(String code) {
    final parts = code.trim().split(':');
    if (parts.length != 6 || parts.first != prefix) return null;
    final bookingId = parts[1];
    final seatId = '${parts[2]}:${parts[3]}:${parts[4]}';
    if (bookingId.isEmpty || StadiumLayout.parse(seatId) == null) return null;
    if (parts[5] != _check(bookingId, seatId)) return null;
    return (bookingId: bookingId, seatId: seatId);
  }

  static String _check(String bookingId, String seatId) {
    final bytes = utf8.encode('kickoff-ticket|$bookingId|$seatId');
    return Sha256.hex(bytes).substring(0, 8);
  }
}
