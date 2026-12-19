import 'dart:async';

import 'package:flutter/material.dart';

import '../../app/app_scope.dart';
import '../../features/auth/presentation/login_page.dart';
import '../../features/auth/presentation/signup_page.dart';
import '../../features/booking/domain/booking.dart';
import '../../features/booking/presentation/checkout_page.dart';
import '../../features/booking/presentation/success_page.dart';
import '../../features/home/presentation/home_shell.dart';
import '../../features/explore/domain/player.dart';
import '../../features/explore/presentation/leaders_page.dart';
import '../../features/explore/presentation/player_page.dart';
import '../../features/explore/presentation/players_page.dart';
import '../../features/explore/presentation/top_teams_page.dart';
import '../../features/matches/domain/football_match.dart';
import '../../features/matches/presentation/match_details_page.dart';
import '../../features/seats/domain/booking_draft.dart';
import '../../features/seats/presentation/seat_selection_page.dart';
import '../../features/settings/presentation/edit_profile_page.dart';
import '../../features/settings/presentation/settings_page.dart';
import '../../features/splash/splash_page.dart';
import '../../features/tickets/presentation/ticket_page.dart';
import '../widgets/placeholder_page.dart';
import 'app_routes.dart';
import 'smooth_route.dart';

/// Single place that turns a route name into a page.
abstract final class AppRouter {
  static Route<dynamic> onGenerateRoute(RouteSettings settings) {
    switch (settings.name) {
      case AppRoutes.splash:
        return SmoothRoute<void>(
          settings: settings,
          fadeOnly: true,
          builder: (context) {
            final auth = AppScope.of(context).auth;
            return SplashPage(
              onFinished: () => unawaited(
                Navigator.of(context).pushReplacementNamed(
                  auth.isSignedIn ? AppRoutes.home : AppRoutes.login,
                ),
              ),
            );
          },
        );
      case AppRoutes.login:
        return SmoothRoute<void>(
          settings: settings,
          fadeOnly: true,
          duration: const Duration(milliseconds: 700),
          builder: (_) => const LoginPage(),
        );
      case AppRoutes.signup:
        return SmoothRoute<void>(
          settings: settings,
          builder: (_) => const SignupPage(),
        );
      case AppRoutes.home:
        return SmoothRoute<void>(
          settings: settings,
          fadeOnly: true,
          duration: const Duration(milliseconds: 700),
          builder: (_) => HomeShell(
            initialIndex: settings.arguments is int
                ? settings.arguments! as int
                : 0,
          ),
        );
      case AppRoutes.matchDetails:
        final match = settings.arguments;
        if (match is! FootballMatch) return _notFound(settings);
        return SmoothRoute<void>(
          settings: settings,
          builder: (_) => MatchDetailsPage(match: match),
        );
      case AppRoutes.seatSelection:
        final forMatch = settings.arguments;
        if (forMatch is! FootballMatch) return _notFound(settings);
        return SmoothRoute<void>(
          settings: settings,
          builder: (_) => SeatSelectionPage(match: forMatch),
        );
      case AppRoutes.checkout:
        final draft = settings.arguments;
        if (draft is! BookingDraft) return _notFound(settings);
        return SmoothRoute<void>(
          settings: settings,
          builder: (_) => CheckoutPage(draft: draft),
        );
      case AppRoutes.success:
        final booking = settings.arguments;
        if (booking is! Booking) return _notFound(settings);
        return SmoothRoute<void>(
          settings: settings,
          fadeOnly: true,
          duration: const Duration(milliseconds: 600),
          builder: (_) => SuccessPage(booking: booking),
        );
      case AppRoutes.ticket:
        final bookingId = settings.arguments;
        if (bookingId is! String) return _notFound(settings);
        return SmoothRoute<void>(
          settings: settings,
          builder: (_) => TicketPage(bookingId: bookingId),
        );
      case AppRoutes.settings:
        return SmoothRoute<void>(
          settings: settings,
          builder: (_) => const SettingsPage(),
        );
      case AppRoutes.editProfile:
        return SmoothRoute<void>(
          settings: settings,
          builder: (_) => const EditProfilePage(),
        );
      case AppRoutes.topTeams:
        return SmoothRoute<void>(
          settings: settings,
          builder: (_) => const TopTeamsPage(),
        );
      case AppRoutes.players:
        return SmoothRoute<void>(
          settings: settings,
          builder: (_) => const PlayersPage(),
        );
      case AppRoutes.player:
        final player = settings.arguments;
        if (player is! Player) return _notFound(settings);
        return SmoothRoute<void>(
          settings: settings,
          builder: (_) => PlayerPage(player: player),
        );
      case AppRoutes.leaders:
        return SmoothRoute<void>(
          settings: settings,
          builder: (_) => const LeadersPage(),
        );
      default:
        return _notFound(settings);
    }
  }

  static Route<dynamic> _notFound(RouteSettings settings) {
    return SmoothRoute<void>(
      settings: settings,
      builder: (_) => const PlaceholderPage(title: 'Page not found'),
    );
  }
}
