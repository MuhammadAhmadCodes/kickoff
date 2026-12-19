import 'package:flutter/foundation.dart';

import '../../matches/domain/football_match.dart';
import '../../seats/domain/stadium_layout.dart';
import 'card_details.dart';

enum BookingStatus { confirmed, cancelled }

/// A completed purchase. It keeps a copy of the match, because fixtures are
/// generated fresh on every launch and a ticket must never change its date.
@immutable
class Booking {
  Booking({
    required this.id,
    required this.userId,
    required this.match,
    required List<String> seatIds,
    required this.subtotal,
    required this.fee,
    required this.createdAt,
    required this.cardBrand,
    required this.cardLast4,
    required this.transactionId,
    this.status = BookingStatus.confirmed,
    this.cancelledAt,
  }) : seatIds = List<String>.unmodifiable(seatIds);

  /// Reference shown to the user and printed in the QR code, e.g. "KO7H2K9P".
  final String id;
  final String userId;
  final FootballMatch match;
  final List<String> seatIds;
  final int subtotal;
  final int fee;
  final DateTime createdAt;
  final CardBrand cardBrand;
  final String cardLast4;
  final String transactionId;
  final BookingStatus status;

  /// When the booking was cancelled (only set for cancelled bookings).
  final DateTime? cancelledAt;

  int get total => subtotal + fee;
  int get seatCount => seatIds.length;
  bool get isCancelled => status == BookingStatus.cancelled;

  /// Confirmed and the match has not started yet.
  bool isUpcoming(DateTime now) => !isCancelled && !match.hasStarted(now);

  /// "North End B5", one entry per seat.
  List<String> get seatLabels {
    return <String>[
      for (final id in seatIds)
        if (StadiumLayout.parse(id) case final ref?)
          '${ref.stand.name} ${ref.shortLabel}',
    ];
  }

  Booking copyWith({
    BookingStatus? status,
    DateTime? cancelledAt,
    List<String>? seatIds,
  }) {
    return Booking(
      id: id,
      userId: userId,
      match: match,
      seatIds: seatIds ?? this.seatIds,
      subtotal: subtotal,
      fee: fee,
      createdAt: createdAt,
      cardBrand: cardBrand,
      cardLast4: cardLast4,
      transactionId: transactionId,
      status: status ?? this.status,
      cancelledAt: cancelledAt ?? this.cancelledAt,
    );
  }

  Map<String, Object?> toJson() => <String, Object?>{
    'id': id,
    'userId': userId,
    'match': match.toJson(),
    'seats': seatIds,
    'subtotal': subtotal,
    'fee': fee,
    'createdAt': createdAt.toIso8601String(),
    'brand': cardBrand.name,
    'last4': cardLast4,
    'txn': transactionId,
    'status': status.name,
    if (cancelledAt != null) 'cancelledAt': cancelledAt!.toIso8601String(),
  };

  /// Returns `null` instead of throwing when the data is damaged.
  static Booking? tryFromJson(Object? json) {
    if (json is! Map) return null;
    final id = json['id'];
    final userId = json['userId'];
    final match = FootballMatch.tryFromJson(json['match']);
    final seats = json['seats'];
    final subtotal = json['subtotal'];
    final fee = json['fee'];
    final createdText = json['createdAt'];
    final createdAt = createdText is String
        ? DateTime.tryParse(createdText)
        : null;
    final cancelledText = json['cancelledAt'];
    final last4 = json['last4'];
    final txn = json['txn'];
    if (id is! String ||
        userId is! String ||
        match == null ||
        seats is! List ||
        subtotal is! int ||
        fee is! int ||
        createdAt == null ||
        last4 is! String ||
        txn is! String) {
      return null;
    }
    final seatIds = <String>[
      for (final s in seats)
        if (s is String && StadiumLayout.parse(s) != null) s,
    ];
    if (seatIds.isEmpty) return null;
    return Booking(
      id: id,
      userId: userId,
      match: match,
      seatIds: seatIds,
      subtotal: subtotal,
      fee: fee,
      createdAt: createdAt,
      cardBrand:
          CardBrand.values.asNameMap()[json['brand']] ?? CardBrand.unknown,
      cardLast4: last4,
      transactionId: txn,
      status:
          BookingStatus.values.asNameMap()[json['status']] ??
          BookingStatus.confirmed,
      cancelledAt: cancelledText is String
          ? DateTime.tryParse(cancelledText)
          : null,
    );
  }
}
