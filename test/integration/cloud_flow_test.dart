import 'package:flutter_test/flutter_test.dart';
import 'package:kickoff/app/app_dependencies.dart';
import 'package:kickoff/core/cloud/cloud_backend.dart';
import 'package:kickoff/core/cloud/memory_remote_auth.dart';
import 'package:kickoff/core/cloud/memory_remote_store.dart';
import 'package:kickoff/core/services/key_value_store.dart';
import 'package:kickoff/features/booking/domain/card_details.dart';
import 'package:kickoff/features/booking/presentation/checkout_controller.dart';
import 'package:kickoff/features/explore/domain/leaderboard.dart';
import 'package:kickoff/features/matches/domain/football_match.dart';
import 'package:kickoff/features/seats/domain/sold_seats.dart';
import 'package:kickoff/features/seats/domain/stadium_layout.dart';
import 'package:kickoff/features/seats/presentation/seat_selection_controller.dart';
import 'package:kickoff/features/tickets/presentation/tickets_controller.dart';

/// The whole app logic running against the cloud layer, with several phones
/// sharing ONE in-memory cloud (the same code path as Firebase, minus the
/// network). Each phone has its own local storage and its own sign-in session.

class Cloud {
  final MemoryRemoteStore store = MemoryRemoteStore();
  final MemoryAuthServer accounts = MemoryAuthServer();
}

class Phone {
  Phone(this.cloud, {MemoryRemoteAuth? auth})
    : auth = auth ?? MemoryRemoteAuth(cloud.accounts) {
    app = AppDependencies(
      store: InMemoryStore(),
      includeTonightMatch: true,
      cloud: CloudBackend(store: cloud.store, auth: this.auth),
    );
  }

  final Cloud cloud;
  final MemoryRemoteAuth auth;
  late final AppDependencies app;

  Future<void> signUp(String name, String email) async {
    final ok = await app.auth.signUp(
      name: name,
      email: email,
      phone: '03001234567',
      password: 'Secret123',
    );
    expect(ok, isTrue, reason: app.auth.error);
    await app.matches.load();
  }

  FootballMatch match(String id) => app.matches.byId(id)!;

  /// The first [count] free seats of [standId] on this phone's seat map.
  Future<List<String>> freeSeats(
    FootballMatch m,
    String standId,
    int count, {
    int skip = 0,
  }) async {
    final map = SeatSelectionController(m, app.seats);
    await map.load();
    final stand = StadiumLayout.standById(standId)!;
    final free = <String>[
      for (var r = 0; r < stand.rows; r++)
        for (var c = 0; c < stand.seatsPerRow; c++)
          if (map.statusOf(stand.seatId(r, c)) == SeatStatus.available)
            stand.seatId(r, c),
    ];
    return free.skip(skip).take(count).toList();
  }

  CheckoutController checkoutFor(FootballMatch m, List<String> seatIds) {
    final selection = SeatSelectionController(m, app.seats);
    for (final id in seatIds) {
      selection.toggle(id);
    }
    final draft = selection.draft!;
    return CheckoutController(
      draft: draft,
      userId: app.auth.user!.id,
      inventory: app.seats,
      payments: app.payments,
      bookings: app.bookings,
    );
  }
}

CardDetails goodCard() => CardDetails(
  number: '4242 4242 4242 4242',
  holder: 'Test Fan',
  expiry: '12/40',
  cvv: '123',
);

Future<void> settle() => Future<void>.delayed(const Duration(milliseconds: 5));

void main() {
  test(
    'an account made on one phone works on another, profile included',
    () async {
      final cloud = Cloud();
      final a = Phone(cloud);
      final b = Phone(cloud);
      await a.signUp('Ayesha Khan', 'ayesha@example.com');

      expect(
        await b.app.auth.signIn(
          email: 'ayesha@example.com',
          password: 'Secret123',
        ),
        isTrue,
      );
      expect(b.app.auth.user!.name, equals('Ayesha Khan'));
      expect(b.app.auth.user!.phone, equals('03001234567'));
      expect(b.app.auth.user!.id, equals(a.app.auth.user!.id));
    },
  );

  test(
    'auth errors are readable and do not reveal which emails exist',
    () async {
      final cloud = Cloud();
      final a = Phone(cloud);
      await a.signUp('Ayesha Khan', 'ayesha@example.com');
      final b = Phone(cloud);

      expect(
        await b.app.auth.signUp(
          name: 'Other',
          email: 'ayesha@example.com',
          phone: '03001234567',
          password: 'Secret123',
        ),
        isFalse,
      );
      expect(b.app.auth.error, contains('already exists'));

      expect(
        await b.app.auth.signIn(
          email: 'ayesha@example.com',
          password: 'Wrong1234',
        ),
        isFalse,
      );
      final wrong = b.app.auth.error;
      expect(
        await b.app.auth.signIn(
          email: 'nobody@example.com',
          password: 'Wrong1234',
        ),
        isFalse,
      );
      expect(b.app.auth.error, equals(wrong));
      expect(wrong, equals('Incorrect email or password.'));

      b.auth.offline = true;
      expect(
        await b.app.auth.signIn(
          email: 'ayesha@example.com',
          password: 'Secret123',
        ),
        isFalse,
      );
      expect(b.app.auth.error, contains('internet'));
    },
  );

  test('profile changes are seen on every phone', () async {
    final cloud = Cloud();
    final a = Phone(cloud);
    await a.signUp('Ayesha Khan', 'ayesha@example.com');
    expect(
      await a.app.auth.updateProfile(name: 'Ayesha K.', phone: '03111111111'),
      isTrue,
    );

    final b = Phone(cloud);
    await b.app.auth.signIn(email: 'ayesha@example.com', password: 'Secret123');
    expect(b.app.auth.user!.name, equals('Ayesha K.'));
    expect(b.app.auth.user!.phone, equals('03111111111'));
  });

  test('tickets follow the fan to a second phone', () async {
    final cloud = Cloud();
    final a = Phone(cloud);
    await a.signUp('Ayesha Khan', 'ayesha@example.com');
    final m = a.match('m1');
    final seats = await a.freeSeats(m, 'west', 2);
    final checkout = a.checkoutFor(m, seats);
    expect(await checkout.pay(goodCard()), isTrue, reason: checkout.error);

    final b = Phone(cloud);
    await b.app.auth.signIn(email: 'ayesha@example.com', password: 'Secret123');
    await b.app.tickets.load(b.app.auth.user!.id);
    expect(b.app.tickets.upcoming.single.id, equals(checkout.booking!.id));
    expect(b.app.tickets.upcoming.single.seatIds, equals(seats));
  });

  test("a fan never sees someone else's tickets", () async {
    final cloud = Cloud();
    final a = Phone(cloud);
    final b = Phone(cloud);
    await a.signUp('Ayesha Khan', 'ayesha@example.com');
    await b.signUp('Bilal Ahmed', 'bilal@example.com');
    final m = a.match('m1');
    expect(
      await a.checkoutFor(m, await a.freeSeats(m, 'west', 1)).pay(goodCard()),
      isTrue,
    );
    await b.app.tickets.load(b.app.auth.user!.id);
    expect(b.app.tickets.upcoming, isEmpty);
  });

  test('two fans racing for the same seat: exactly one gets it', () async {
    final cloud = Cloud();
    final a = Phone(cloud);
    final b = Phone(cloud);
    await a.signUp('Ayesha Khan', 'ayesha@example.com');
    await b.signUp('Bilal Ahmed', 'bilal@example.com');
    final m = a.match('m1');
    final seats = await a.freeSeats(m, 'west', 2);

    final ca = a.checkoutFor(m, seats);
    final cb = b.checkoutFor(m, seats);
    final results = await Future.wait(<Future<bool>>[
      ca.pay(goodCard()),
      cb.pay(goodCard()),
    ]);
    expect(results.where((r) => r).length, equals(1));

    final loser = results[0] ? cb : ca;
    final loserApp = results[0] ? b.app : a.app;
    expect(loser.booking, isNull);
    expect(loser.error, isNotNull);
    expect(await loserApp.bookings.listFor(loserApp.auth.user!.id), isEmpty);

    // Whoever won owns both seats, nobody owns half of them.
    final taken = await a.app.seats.unavailableSeats(m);
    for (final id in seats) {
      expect(taken, contains(id));
    }
  });

  test(
    'a booking is all or nothing: one taken seat blocks the whole order',
    () async {
      final cloud = Cloud();
      final a = Phone(cloud);
      final b = Phone(cloud);
      await a.signUp('Ayesha Khan', 'ayesha@example.com');
      await b.signUp('Bilal Ahmed', 'bilal@example.com');
      final m = a.match('m1');
      final seats = await a.freeSeats(m, 'west', 3);
      expect(
        await a.checkoutFor(m, <String>[seats[1]]).pay(goodCard()),
        isTrue,
      );

      final all = b.checkoutFor(m, seats);
      expect(await all.pay(goodCard()), isFalse);
      final taken = await b.app.seats.unavailableSeats(m);
      expect(taken, isNot(contains(seats[0])));
      expect(taken, isNot(contains(seats[2])));
    },
  );

  test(
    "another fan's booking appears on your open seat map and drops your pick",
    () async {
      final cloud = Cloud();
      final a = Phone(cloud);
      final b = Phone(cloud);
      await a.signUp('Ayesha Khan', 'ayesha@example.com');
      await b.signUp('Bilal Ahmed', 'bilal@example.com');
      final m = a.match('m1');
      final seats = await a.freeSeats(m, 'west', 2);

      // Bilal is looking at the map and has picked both seats.
      final map = SeatSelectionController(m, b.app.seats);
      final lost = <String>[];
      map.onSeatsLost = lost.addAll;
      await map.load();
      map.startLive();
      map.toggle(seats[0]);
      map.toggle(seats[1]);
      expect(map.selectedCount, equals(2));

      // Ayesha books the first seat.
      expect(
        await a.checkoutFor(m, <String>[seats[0]]).pay(goodCard()),
        isTrue,
      );
      await settle();

      expect(map.statusOf(seats[0]), equals(SeatStatus.booked));
      expect(map.selectedIds, equals(<String>[seats[1]]));
      expect(lost, equals(<String>[seats[0]]));
      map.dispose();
    },
  );

  test('cancelling frees the seat for everybody, live', () async {
    final cloud = Cloud();
    final a = Phone(cloud);
    final b = Phone(cloud);
    await a.signUp('Ayesha Khan', 'ayesha@example.com');
    await b.signUp('Bilal Ahmed', 'bilal@example.com');
    final m = a.match('m1');
    final seat = (await a.freeSeats(m, 'west', 1)).single;
    final checkout = a.checkoutFor(m, <String>[seat]);
    expect(await checkout.pay(goodCard()), isTrue);

    final map = SeatSelectionController(m, b.app.seats);
    await map.load();
    map.startLive();
    expect(map.statusOf(seat), equals(SeatStatus.booked));

    await a.app.tickets.load(a.app.auth.user!.id);
    expect(
      await a.app.tickets.cancel(checkout.booking!.id),
      equals(CancelResult.cancelled),
    );
    await settle();
    expect(map.statusOf(seat), equals(SeatStatus.available));

    // And Bilal can now book it.
    expect(map.toggle(seat), equals(ToggleResult.selected));
    expect(await b.checkoutFor(m, <String>[seat]).pay(goodCard()), isTrue);
    map.dispose();
  });

  test(
    'changing a seat frees the old one for others and takes the new one',
    () async {
      final cloud = Cloud();
      final a = Phone(cloud);
      final b = Phone(cloud);
      await a.signUp('Ayesha Khan', 'ayesha@example.com');
      await b.signUp('Bilal Ahmed', 'bilal@example.com');
      final m = a.match('m1');
      final seats = await a.freeSeats(m, 'west', 2);
      final checkout = a.checkoutFor(m, <String>[seats[0]]);
      expect(await checkout.pay(goodCard()), isTrue);
      await a.app.tickets.load(a.app.auth.user!.id);

      final map = SeatSelectionController(m, b.app.seats);
      await map.load();
      map.startLive();

      expect(
        await a.app.tickets.changeSeat(
          checkout.booking!.id,
          seats[0],
          seats[1],
        ),
        equals(SeatChangeResult.changed),
      );
      await settle();
      expect(map.statusOf(seats[0]), equals(SeatStatus.available));
      expect(map.statusOf(seats[1]), equals(SeatStatus.booked));

      // Bilal cannot take the seat Ayesha moved to.
      expect(
        await b.app.seats
            .reserve(m, <String>{seats[1]})
            .then<bool>((_) => true, onError: (Object _) => false),
        isFalse,
      );
      map.dispose();
    },
  );

  test(
    'losing the connection while booking leaves no seat held and no ticket',
    () async {
      final cloud = Cloud();
      final a = Phone(cloud);
      await a.signUp('Ayesha Khan', 'ayesha@example.com');
      final m = a.match('m1');
      final seats = await a.freeSeats(m, 'west', 2);

      final checkout = a.checkoutFor(m, seats);
      cloud.store.offline = true;
      expect(await checkout.pay(goodCard()), isFalse);
      expect(checkout.error, isNotNull);
      cloud.store.offline = false;

      expect(await a.app.seats.unavailableSeats(m), isNot(contains(seats[0])));
      expect(await a.app.bookings.listFor(a.app.auth.user!.id), isEmpty);
    },
  );

  test('if saving the booking fails the seats are given back', () async {
    final cloud = Cloud();
    final a = Phone(cloud);
    await a.signUp('Ayesha Khan', 'ayesha@example.com');
    final m = a.match('m1');
    final seats = await a.freeSeats(m, 'west', 1);
    final checkout = a.checkoutFor(m, seats);

    // The seat transaction goes through, then the connection drops for the
    // next write (saving the booking). The rollback write succeeds again.
    final before = cloud.store.writeAttempts;
    cloud.store.failAttempts.add(before + 2);
    final paid = await checkout.pay(goodCard());
    await settle();

    expect(paid, isFalse);
    expect(
      await a.app.seats.unavailableSeats(m),
      isNot(contains(seats.single)),
    );
  });

  test(
    'the leaderboard is shared: points appear for every fan, live',
    () async {
      final cloud = Cloud();
      final a = Phone(cloud);
      final b = Phone(cloud);
      await a.signUp('Ayesha Khan', 'ayesha@example.com');
      await b.signUp('Bilal Ahmed', 'bilal@example.com');

      final seen = <List<FanRow>>[];
      final sub = b.app.leaderboard.watchFans().listen(seen.add);
      await settle();

      final m = a.match('m1');
      expect(
        await a.checkoutFor(m, await a.freeSeats(m, 'west', 2)).pay(goodCard()),
        isTrue,
      );
      await a.app.tickets.load(a.app.auth.user!.id); // publishes her points
      await settle();
      await sub.cancel();

      final latest = seen.last;
      final ayesha = latest.singleWhere((r) => r.name == 'Ayesha Khan');
      expect(ayesha.points, equals(80)); // 2 seats x 40 points
      expect(ayesha.id, equals(a.app.auth.user!.id));
      expect(b.app.leaderboard.isShared, isTrue);

      // Bilal's own ranked view puts her ahead of him (0 points).
      final ranked = FanLeaderboard.rank(
        rows: latest,
        youId: b.app.auth.user!.id,
        youName: 'Bilal Ahmed',
        youPoints: 0,
      );
      expect(ranked.first.name, equals('Ayesha Khan'));
      expect(ranked.singleWhere((e) => e.isYou).rank, equals(2));
    },
  );

  test('cancelling takes the points back off the shared leaderboard', () async {
    final cloud = Cloud();
    final a = Phone(cloud);
    await a.signUp('Ayesha Khan', 'ayesha@example.com');
    final m = a.match('m1');
    final checkout = a.checkoutFor(m, await a.freeSeats(m, 'west', 1));
    expect(await checkout.pay(goodCard()), isTrue);
    await a.app.tickets.load(a.app.auth.user!.id);
    await settle();
    Future<int> points() async => (await a.app.leaderboard.watchFans().first)
        .singleWhere((r) => r.id == a.app.auth.user!.id)
        .points;
    expect(await points(), equals(40));

    await a.app.tickets.cancel(checkout.booking!.id);
    await settle();
    expect(await points(), equals(0));
  });

  test('without a cloud nothing is shared and the app still works', () async {
    final local = AppDependencies(store: InMemoryStore());
    expect(local.isCloud, isFalse);
    expect(local.leaderboard.isShared, isFalse);
    final rows = await local.leaderboard.watchFans().first;
    expect(rows, isNotEmpty);
  });

  test('restarting the app keeps the cloud session and tickets', () async {
    final cloud = Cloud();
    final auth = MemoryRemoteAuth(cloud.accounts);
    final first = Phone(cloud, auth: auth);
    await first.signUp('Ayesha Khan', 'ayesha@example.com');
    final m = first.match('m2');
    final checkout = first.checkoutFor(m, await first.freeSeats(m, 'north', 1));
    expect(await checkout.pay(goodCard()), isTrue);

    final second = Phone(cloud, auth: auth); // same phone, app restarted
    await second.app.auth.restore();
    expect(second.app.auth.isSignedIn, isTrue);
    await second.app.tickets.load(second.app.auth.user!.id);
    expect(second.app.tickets.upcoming.single.id, equals(checkout.booking!.id));
  });

  test('sold-out seats from the stadium data still cannot be booked', () async {
    final cloud = Cloud();
    final a = Phone(cloud);
    await a.signUp('Ayesha Khan', 'ayesha@example.com');
    final m = a.match('m1');
    final sold = SoldSeats.forMatch(m).first;
    final checkout = a.checkoutFor(m, <String>[sold]);
    // The seat map would not even let it be picked, so go straight to the inventory.
    expect(
      await a.app.seats
          .reserve(m, <String>{sold})
          .then<bool>((_) => true, onError: (Object _) => false),
      isFalse,
    );
    expect(checkout.booking, isNull);
  });
}
