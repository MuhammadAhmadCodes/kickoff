import 'dart:async';

import 'package:flutter/material.dart';

import '../../../app/app_scope.dart';
import '../../../core/routing/app_routes.dart';
import '../../../core/widgets/empty_state.dart';
import '../../../core/widgets/fade_slide_in.dart';
import '../../../core/widgets/skeleton.dart';
import '../../booking/domain/booking.dart';
import '../../matches/presentation/matches_controller.dart' show LoadState;
import '../../settings/presentation/widgets/reminder_banner.dart';
import 'widgets/booking_card.dart';

/// "Tickets" tab: upcoming bookings and past or cancelled ones.
class TicketsTab extends StatefulWidget {
  const TicketsTab({super.key, required this.onBrowse});

  final VoidCallback onBrowse;

  @override
  State<TicketsTab> createState() => _TicketsTabState();
}

class _TicketsTabState extends State<TicketsTab> {
  bool _showPast = false;

  Future<void> _refresh() async {
    final deps = AppScope.of(context);
    final id = deps.auth.user?.id;
    if (id != null) await deps.tickets.load(id);
  }

  void _open(Booking booking) {
    unawaited(
      Navigator.of(context).pushNamed(AppRoutes.ticket, arguments: booking.id),
    );
  }

  @override
  Widget build(BuildContext context) {
    final tickets = AppScope.of(context).tickets;
    final theme = Theme.of(context);

    return SafeArea(
      bottom: false,
      child: ListenableBuilder(
        listenable: tickets,
        builder: (context, _) {
          final upcoming = tickets.upcoming;
          final past = tickets.past;
          final list = _showPast ? past : upcoming;
          final now = tickets.now;

          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Padding(
                padding: const EdgeInsets.fromLTRB(24, 16, 24, 14),
                child: Text(
                  'My tickets',
                  style: theme.textTheme.headlineMedium,
                ),
              ),
              const ReminderBanner(),
              const SizedBox(height: 6),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24),
                child: SizedBox(
                  width: double.infinity,
                  child: SegmentedButton<bool>(
                    showSelectedIcon: false,
                    segments: <ButtonSegment<bool>>[
                      ButtonSegment<bool>(
                        value: false,
                        label: Text('Upcoming (${upcoming.length})'),
                      ),
                      ButtonSegment<bool>(
                        value: true,
                        label: Text('Past (${past.length})'),
                      ),
                    ],
                    selected: <bool>{_showPast},
                    onSelectionChanged: (s) =>
                        setState(() => _showPast = s.first),
                  ),
                ),
              ),
              const SizedBox(height: 14),
              Expanded(child: _content(context, tickets.state, list, now)),
            ],
          );
        },
      ),
    );
  }

  Widget _content(
    BuildContext context,
    LoadState state,
    List<Booking> list,
    DateTime now,
  ) {
    switch (state) {
      case LoadState.idle:
      case LoadState.loading:
        // Scrollable only so the placeholder can never overflow a short screen.
        return const SingleChildScrollView(
          physics: NeverScrollableScrollPhysics(),
          padding: EdgeInsets.symmetric(horizontal: 20),
          child: Column(
            children: <Widget>[
              SkeletonBox(height: 190, radius: 26),
              SizedBox(height: 16),
              SkeletonBox(height: 190, radius: 26),
            ],
          ),
        );
      case LoadState.error:
        return EmptyState(
          icon: Icons.wifi_off_rounded,
          title: 'Could not load tickets',
          message: 'Please try again.',
          action: FilledButton(
            onPressed: () => unawaited(_refresh()),
            child: const Text('Try again'),
          ),
        );
      case LoadState.loaded:
        break;
    }

    if (list.isEmpty) {
      // A scroll view is needed so pull-to-refresh also works on an empty list.
      return RefreshIndicator(
        onRefresh: _refresh,
        child: LayoutBuilder(
          builder: (context, constraints) => SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            child: SizedBox(
              height: constraints.maxHeight,
              child: _showPast
                  ? const EmptyState(
                      icon: Icons.history_rounded,
                      title: 'No past tickets',
                      message: 'Finished and cancelled bookings show up here.',
                    )
                  : EmptyState(
                      icon: Icons.confirmation_number_outlined,
                      title: 'No upcoming tickets',
                      message:
                          'Tickets you book will appear here, ready to scan at the gate.',
                      action: FilledButton(
                        onPressed: widget.onBrowse,
                        child: const Text('Browse matches'),
                      ),
                    ),
            ),
          ),
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: _refresh,
      child: ListView.builder(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
        itemCount: list.length,
        itemBuilder: (context, i) {
          final booking = list[i];
          return Padding(
            key: ValueKey<String>(booking.id),
            padding: const EdgeInsets.only(bottom: 16),
            child: FadeSlideIn(
              delay: Duration(milliseconds: i < 4 ? 60 * i : 0),
              child: BookingCard(
                booking: booking,
                now: now,
                onTap: () => _open(booking),
              ),
            ),
          );
        },
      ),
    );
  }
}
