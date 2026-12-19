# KickOff - Stadium Ticket Booking App

KickOff is a Flutter app for booking stadium tickets. It opens with an animated splash (a striker kicks the ball and the camera zooms out to a floodlit stadium), then lets a fan sign in, pick a match, choose exact seats on an interactive stadium map, pay (demo mode), and keep the ticket with a QR code. Seat availability and the fan leaderboard are shared live between all users through Firebase.

- **Live demo:** https://muhammadahmadcodes.github.io/kickoff/
- **Android APK:** https://github.com/MuhammadAhmadCodes/kickoff/releases/latest/download/app-release.apk
- **All releases:** https://github.com/MuhammadAhmadCodes/kickoff/releases

## Screenshots

Captured from the Android APK built by GitHub Actions.

| Home | Your seats | Booking confirmed | Ticket QR |
|:--:|:--:|:--:|:--:|
| <img src="docs/screenshots/home.jpg" width="200" alt="Home"> | <img src="docs/screenshots/seats.jpg" width="200" alt="Your seats"> | <img src="docs/screenshots/booking.jpg" width="200" alt="Booking confirmed"> | <img src="docs/screenshots/ticket.jpg" width="200" alt="Ticket with QR code"> |

## Features

- Animated splash with a run-up, kick and zoom into the stadium (tap to skip, respects reduce-motion)
- Email and password sign-up and sign-in (Firebase Auth)
- Match list with team form, stadium and date details
- Interactive stadium map with per-stand seat selection and live availability
- Booking with simulated card payment (demo mode, only the last 4 digits are stored)
- Tickets with QR code, plus "View my seats" and "Change seat" (allowed until 3 hours before kick-off, same category only)
- Fan Points, Top Teams, Star Players with radar profile, Predicted line-ups
- Live Fan Leaders leaderboard shared across all users (Cloud Firestore)
- Black and lime dark theme with hover and touch lift animations on cards
- Falls back to device-only storage when Firebase is not configured

## Tech stack

Flutter 3 and Dart 3, Material 3, Poppins font, `firebase_core`, `firebase_auth`, `cloud_firestore`, `shared_preferences`, `qr_flutter`. State is handled with `ChangeNotifier` and an `InheritedWidget`; code is organised feature-first (domain, data, presentation). More detail is in [docs/ARCHITECTURE.md](docs/ARCHITECTURE.md).

## How to run

```bash
flutter pub get
flutter run
```

To run in the browser: `flutter run -d chrome`. Firebase setup is described in [FIREBASE_SETUP.md](FIREBASE_SETUP.md).

## Deployment

- Every push to `main` builds the web app and publishes it to GitHub Pages (`.github/workflows/deploy-web.yml`).
- Pushing a tag that starts with `v` (for example `v1.0.0`) builds the Android APK and attaches it to a GitHub Release (`.github/workflows/release-apk.yml`).

## Author

Muhammad Ahmad - Registration no. 2501822 - BSCSev-III-C, Air University
Mobile Computing lab project
