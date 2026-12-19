import '../core/cloud/cloud_backend.dart';
import '../core/config/demo_mode.dart';
import '../core/services/key_value_store.dart';
import '../core/services/shared_prefs_store.dart';
import '../core/theme/theme_controller.dart';
import '../features/auth/data/cloud_auth_repository.dart';
import '../features/auth/data/local_auth_repository.dart';
import '../features/auth/presentation/auth_controller.dart';
import '../features/booking/data/booking_repository.dart';
import '../features/booking/data/cloud_booking_repository.dart';
import '../features/booking/data/payment_gateway.dart';
import '../features/explore/data/leaderboard_repository.dart';
import '../features/matches/data/match_repository.dart';
import '../features/matches/presentation/matches_controller.dart';
import '../features/seats/data/cloud_seat_inventory.dart';
import '../features/seats/data/seat_inventory.dart';
import '../features/settings/presentation/reminder_controller.dart';
import '../features/tickets/presentation/tickets_controller.dart';

/// Composition root: every long-lived service and controller is created here
/// once and handed to the widget tree through `AppScope`.
class AppDependencies {
  AppDependencies({
    required this.store,
    Duration authLatency = Duration.zero,
    Duration matchesLatency = Duration.zero,
    Duration seatsLatency = Duration.zero,
    Duration paymentLatency = Duration.zero,
    bool includeTonightMatch = false,
    bool lenientCards = false,
    this.cloud,
  }) : theme = ThemeController(store),
       auth = AuthController(
         cloud == null
             ? LocalAuthRepository(store, latency: authLatency)
             : CloudAuthRepository(cloud.auth, cloud.store),
       ),
       matches = MatchesController(
         LocalMatchRepository(
           latency: matchesLatency,
           includeTonight: includeTonightMatch,
         ),
       ),
       seats = cloud == null
           ? LocalSeatInventory(store, latency: seatsLatency)
           : CloudSeatInventory(
               cloud.store,
               currentUserId: () => cloud.auth.current?.uid,
             ),
       payments = SimulatedPaymentGateway(
         latency: paymentLatency,
         lenientCards: lenientCards,
       ),
       bookings = cloud == null
           ? LocalBookingRepository(store)
           : CloudBookingRepository(cloud.store),
       leaderboard = cloud == null
           ? const LocalLeaderboardRepository()
           : CloudLeaderboardRepository(cloud.store),
       reminders = ReminderController(store);

  final KeyValueStore store;

  /// The cloud database and sign-in service, or `null` when the app runs on
  /// this device only.
  final CloudBackend? cloud;
  bool get isCloud => cloud != null;
  final ThemeController theme;
  final AuthController auth;
  final MatchesController matches;
  final SeatInventory seats;
  final PaymentGateway payments;
  final BookingRepository bookings;
  final ReminderController reminders;
  final LeaderboardRepository leaderboard;

  late final TicketsController tickets = TicketsController(
    bookings: bookings,
    inventory: seats,
    payments: payments,
    onStats: (userId, stats) async {
      final user = auth.user;
      if (user == null || user.id != userId) return;
      await leaderboard.publish(user, stats);
    },
  );

  /// Opens real storage and restores the previous session. If the storage
  /// plugin fails the app still starts, using a temporary in-memory store.
  ///
  /// Pass [cloud] (see `FirebaseBootstrap`) to use the shared cloud database.
  static Future<AppDependencies> create({CloudBackend? cloud}) async {
    KeyValueStore store;
    try {
      store = await SharedPrefsStore.open();
    } on Object {
      store = InMemoryStore();
    }
    final deps = AppDependencies(
      store: store,
      authLatency: const Duration(milliseconds: 450),
      matchesLatency: const Duration(milliseconds: 650),
      seatsLatency: const Duration(milliseconds: 350),
      paymentLatency: const Duration(milliseconds: 1600),
      includeTonightMatch: true,
      lenientCards: DemoMode.anyCard,
      cloud: cloud,
    );
    await deps.auth.restore();
    return deps;
  }

  /// Dependencies for tests: no plugins, nothing persisted, no delays.
  factory AppDependencies.inMemory({CloudBackend? cloud}) =>
      AppDependencies(store: InMemoryStore(), cloud: cloud);
}
