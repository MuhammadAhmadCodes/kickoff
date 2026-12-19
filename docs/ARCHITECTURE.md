# KickOff: Stadium Ticket Booking App

An animated, aesthetic Flutter app for booking football stadium tickets.
Mobile Computing lab project by Muhammad Ahmad (2501822).

## Run it

You need Flutter 3.29 or newer (`flutter --version`).

```bash
cd kickoff
flutter create . --platforms=android,ios   # generates the android/ and ios/ folders only
flutter pub get
flutter run
```

`flutter create .` keeps the existing `lib/`, `pubspec.yaml` and `test/` files and only adds
the missing platform folders. Run the tests with `flutter test` and the static checks with
`flutter analyze`.

## Modules

| # | Module | Status |
|---|--------|--------|
| 0 | Core: theme (light and dark), shared widgets, storage, validators | Done |
| 1 | Animated splash: a striker faces the camera, runs in from far away (growing as he gets closer), kicks, the ball fills the screen, camera pulls back to the stadium (about 4.7 s) | Done |
| 2 | Authentication: sign up, sign in, sign out, saved session | Done |
| 3 | Matches and match details: search, filters, featured carousel, details, bottom navigation | Done |
| 4 | Interactive seat selection: stadium map, zoomable seat grid, live total, double-booking protection | Done |
| 5 | Booking and payment: order summary, simulated card payment, rollback on failure, animated confirmation | Done |
| 6 | My tickets: list, flip-card tickets with QR per seat, history, cancellation with refund | Done |
| 7 | Settings: light/dark/auto theme, in-app match reminders, edit profile | Done |
| 9 | Redesign and extras: black and lime theme (dark by default), hover/touch lift on every card, fan points, Top Teams, star players, predicted line-ups, fan leaders | Done |
| 10 | View and change your seat: "View my seats" page (map of the stadium and stand with your seats lit up, stand/row/seat/category per seat), change a seat to another free seat of the same category up to 3 hours before kick-off | Done |
| 11 | Shared database (Firebase): accounts in Firebase Auth, bookings, taken seats and the fan leaderboard in Cloud Firestore, live seat maps and live leaderboard for every fan | Done in code. Needs your Firebase project (see FIREBASE_SETUP.md) |
| 8 | Testing, review and polish: end-to-end flow tests, text-scale and overflow hardening, on-device checklist | Done (on-device run still to do, see TESTING.md) |

## Project structure

```
lib/
  main.dart                  entry point
  app/                       app shell: MaterialApp, dependency container (AppScope)
  core/
    theme/                   colours, light/dark theme, theme controller
    routing/                 route names, router, page transition
    services/                storage interface + SharedPreferences implementation
    utils/                   validators, formatters, password hashing
    widgets/                 reusable UI (buttons, fields, background, animations)
  features/
    splash/                  start-up animation
    explore/                 fan points and levels, top teams, star players, line-ups, fan leaders
    auth/                    data (repository) / domain (models) / presentation (pages, controller)
    matches/                 fixtures, filters, match cards, details page
    booking/                 bookings, pricing, simulated payment gateway, checkout and confirmation screens
    tickets/                 ticket list, flip-card ticket page with QR codes, cancellation rules
    settings/                settings page, edit profile, reminder rules and banner
    seats/                   stadium layout, seat inventory, selection controller, map and seat grid
    home/                    bottom-navigation shell and profile tab
test/                        unit, widget and end-to-end flow tests mirroring lib/
TESTING.md                   manual on-device checklist
```

Each feature keeps its logic (models, repositories, controllers) free of widgets, so it can be
tested on its own. Screens only call controllers.

## Design notes

- **State management**: plain `ChangeNotifier` controllers and `ListenableBuilder`; no extra packages.
- **Storage**: everything goes through the `KeyValueStore` interface. Accounts and bookings are kept
  on the device with `shared_preferences`.
- **Firebase later**: `AuthRepository` is an interface. A Firebase implementation can replace
  `LocalAuthRepository` in `app/app_dependencies.dart` without changing any screen.
- **Payments**: `PaymentGateway` is an interface; `SimulatedPaymentGateway` moves no real money. In demo mode
  (`DemoMode.anyCard` in `core/config/demo_mode.dart`, on by default) any 16-digit number, any MM/YY expiry
  and any 3-4 digit CVV is accepted; set it to `false` for strict card checks. `4242 4242 4242 4242` is the
  usual test card; a number ending `0002` is declined, `9995` has insufficient funds,
  `0119` simulates a bank timeout. Card numbers are never saved, only the brand and last four digits.
- **Safe checkout**: seats are held first, then the card is charged, then the booking is saved. If a later
  step fails, the earlier ones are undone (seats released, payment refunded).
- **Cancellation**: free until 24 hours before kick-off; the ticket price is refunded, the service fee is
  not. The booking is marked cancelled first, then refunded; if the refund fails the booking is restored.
- **Ticket QR**: one code per seat (`KO1:<booking>:<stand>:<row>:<seat>:<check>`). The check stops typos and made-up
  seats, but without a server secret it is a demo, not protection against forgery.
- **Reminders**: shown inside the app (a banner on the Matches and Tickets tabs) once a booked match is
  within the chosen lead time (1 day, 3 hours or 1 hour). They do not appear while the app is closed;
  real push notifications would need a notification plugin and platform setup.
- **Passwords** in the local store are salted and hashed, never saved as plain text.
- **Splash**: one `AnimationController` drives a `CustomPainter`. The crowd in the stands is drawn
  once into an image and reused, so the animation stays smooth. Tap the screen to skip it. If the
  device has "reduce motion" turned on, it shows the final frame briefly instead.
- **Look**: near-black green surfaces with one lime accent (`#B4EB52`) and a calmer mint, like the
  reference screenshots. Dark mode is the default for new installs; light mode uses the same accent
  family on soft green-white. All colours live in `core/theme/app_colors.dart` and `app_palette.dart`.
- **Hover effect**: `HoverLift` raises a card a few pixels, grows it slightly and adds a soft lime glow
  while the mouse is over it (web, desktop) or a finger rests on it (phones). It wraps match, featured,
  ticket, summary, profile, settings and info cards, and every card on the new screens.
- **Fan points**: every seat at a match you attended earns 100 points, every seat booked for a match to
  come earns 40, cancelled bookings earn nothing. Levels: Rookie, Regular (150), Supporter (500),
  Legend (1,200). The leaderboard mixes the signed-in user with made-up regular fans.
- **Teams, players, line-ups**: all made up and generated from the team id with a fixed hash, so a team
  always has the same eleven, formation and league record on every launch. Number 10 is each team's star.
  Replace `SquadSeed` and `Standings` with real data when a backend exists.
- **Fonts**: Poppins is bundled in `assets/fonts` (SIL Open Font License), so the app works offline.
- On the newest Flutter versions the editor may underline `package:flutter/material.dart` as deprecated in
  favour of `material_ui`. It is only a hint; the app works as is, and `analysis_options.yaml` silences it
  (remove the `deprecated_member_use: ignore` line to see all deprecation hints again).

## Database (Firebase)

The app has two storage modes and picks one at start-up:

| Mode | When | What it means |
|------|------|---------------|
| **Firebase** (shared) | `lib/firebase_options.dart` was generated by `flutterfire configure` and there is internet | One database for every fan: accounts, bookings, taken seats, leaderboard. Seat maps and the leaderboard update live on every phone |
| **This device only** | Firebase not set up or not reachable | Everything is stored on the phone (as before). The app keeps working. The leaderboard uses sample fans |

Settings > Database shows which mode is active. **Setup takes about 15 minutes: see
[FIREBASE_SETUP.md](FIREBASE_SETUP.md)**. Security rules are in `firestore.rules`.

Why Firebase and not a local database such as SQLite: a local database lives on one phone, so it can
never tell another fan that a seat was just taken or update a shared leaderboard. Firestore keeps one
copy that everyone reads, and pushes changes to open screens in real time.

| Collection | Document | Purpose |
|------------|----------|---------|
| `users` | `{uid}` | profile (name, phone, email) |
| `bookings` | `{bookingId}` | a ticket order with its seats and prices |
| `matches/{matchId}/seats` | `{seatId}` | one document per taken seat; created inside a transaction, so a seat can never be sold twice |
| `fans` | `{uid}` | leaderboard row: name and points, updated whenever your bookings change |

How the code is organised: the screens and controllers only know small interfaces (`AuthRepository`,
`BookingRepository`, `SeatInventory`, `LeaderboardRepository`). Each has a local version and a cloud
version. The cloud versions talk to a tiny `RemoteStore`/`RemoteAuth` layer (`lib/core/cloud`), which
has a Firestore/Firebase Auth implementation (`lib/core/cloud/firebase`) and an in-memory twin used by
the tests. All booking, seat and leaderboard rules are therefore tested without a network; only the
thin Firebase adapter files (about 200 lines) can be verified only on a real project.

## Viewing and changing a seat

Open a ticket and tap **View my seats**. The page shows a small stadium with the stands that hold your
seats lit up, a card per seat (stand, row, seat number, category, price), and a zoomed picture of the
selected stand with your seat ringed. Row A is the row closest to the pitch.

**Change this seat** opens the same stadium map and seat grid used for booking, with three rules:

- **Deadline:** seats can be changed until **3 hours before kick-off** (`SeatChangePolicy`). After that
  the buttons turn into "Locked" and the page says why. Cancelling stays free only until 24 hours
  before kick-off, so changing is allowed later than cancelling.
- **Same category:** the new seat must be free and in the same ticket category (for example another
  Standard stand), so the price never changes and no extra payment or refund is needed. Other stands
  are greyed out as "Other category". Changing to a cheaper or dearer category is not supported.
- **Safe swap:** the new seat is reserved first, the booking is saved, and only then the old seat is
  released. If saving fails the new seat is given back, so a booking never loses its seat and a seat is
  never held by nobody. If someone else takes the seat first, you are told and nothing changes.

The ticket QR code is built from the booking and the seat, so it updates by itself after a change.

## Demo fixture: the "Tonight" match

Match data is generated relative to the current time each time the app starts. The match list also
includes one extra fixture, **Tonight**, kicking off a few hours from launch, so you can demonstrate
the in-app reminder banner, the "cancellation closed" rule (less than 24 hours to kick-off), the "seat change locked" rule (less than 3 hours to kick-off) and
"sales close" without waiting. Its kick-off time is fixed once per app session and moves when you
relaunch. Other matches keep stable ids (`m1` to `m10`) but their dates shift on each launch; a saved
booking keeps its own copy of the match (teams, date, venue), so tickets never change after purchase.

## Testing

| Layer | What it covers | Status |
|-------|----------------|--------|
| Logic tests (`test/core`, `test/features/*/*_test.dart`) | validators, hashing, storage, theme, filters, seat layout and inventory, pricing, payment gateway, checkout rollback, cancellation and refunds, seat changes (3 h rule, same category, rollback), QR codes, reminders, splash timeline, squads, formations, standings, fan points, leaderboard | About 370 tests, all passing when run on the Dart VM |
| End-to-end flow (`test/integration/booking_flow_test.dart`) | sign up, browse, pick seats, pay, ticket, cancel, double-booking, payment failures, Tonight fixture | 12 tests, passing, plus 17 more in `cloud_flow_test.dart`: two phones sharing one in-memory cloud (seat races, live maps, rollback, leaderboard) |
| Widget tests (`*_widget_test.dart`, `widget_test.dart`) | screens render and respond: matches, seats, checkout, tickets, settings, explore screens, app start | Written and statically analysed, **not yet run** (needs the Flutter engine) |
| Static analysis | `flutter analyze` rules in `analysis_options.yaml` | Clean in the review environment |

Run everything with `flutter test`. The build environment used to write this project had no Flutter
engine, so nothing was run on a phone or emulator: screen layout, animation smoothness, the widget
tests, keyboard behaviour and QR scanning still need checking with `TESTING.md`.

## Known limitations

- Without Firebase set up, accounts, bookings and seat holds live on the device only, so two phones do
  not share seat availability. With Firebase they do (see above).
- Fan points and bookings are written by the app, not by a trusted server, so a determined user could
  edit their own points. The rules protect other fans' data. A production version would use Cloud
  Functions after a real payment.
- The payment gateway is simulated; no real money moves and no card data is stored.
- Reminders appear only while the app is open.
- QR codes are demo-grade (checksum, not signed) and are not tied to a real gate scanner.
- Dates of the sample matches shift on each launch (see the Tonight note above).
- Text size is limited to 90% to 130% of the system setting so fixed-size cards stay readable.
