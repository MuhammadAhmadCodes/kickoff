import 'dart:async';

import 'package:flutter/material.dart';

import '../../../app/app_scope.dart';
import '../../../core/routing/app_routes.dart';
import '../../../core/routing/smooth_route.dart';
import '../../../core/theme/app_palette.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/app_snack.dart';
import '../../../core/widgets/empty_state.dart';
import '../../../core/widgets/fade_slide_in.dart';
import '../../../core/widgets/gradient_background.dart';
import '../../../core/widgets/skeleton.dart';
import '../../matches/domain/football_match.dart';
import '../../matches/domain/ticket_tier.dart';
import '../../matches/presentation/matches_controller.dart' show LoadState;
import '../../matches/presentation/widgets/tier_card.dart';
import '../domain/stadium_layout.dart';
import '../domain/stand.dart';
import 'seat_selection_controller.dart';
import 'stand_seats_page.dart';
import 'widgets/selection_bar.dart';
import 'widgets/stadium_map.dart';

/// Step 1 of booking: pick a stand on the stadium map, then pick seats in it.
class SeatSelectionPage extends StatefulWidget {
  const SeatSelectionPage({super.key, required this.match});

  final FootballMatch match;

  @override
  State<SeatSelectionPage> createState() => _SeatSelectionPageState();
}

class _SeatSelectionPageState extends State<SeatSelectionPage> {
  SeatSelectionController? _controller;
  bool _checking = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_controller != null) return;
    final c = SeatSelectionController(widget.match, AppScope.of(context).seats);
    _controller = c;
    c.onSeatsLost = (ids) {
      if (!mounted) return;
      showAppSnack(
        context,
        ids.length == 1
            ? 'Another fan just booked one of your seats, so we removed it.'
            : 'Another fan just booked ${ids.length} of your seats, so we removed them.',
        error: true,
      );
    };
    unawaited(c.load());
    c.startLive();
  }

  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }

  void _openStand(Stand stand) {
    final c = _controller!;
    unawaited(
      Navigator.of(context).push<void>(
        SmoothRoute<void>(
          builder: (_) => StandSeatsPage(stand: stand, controller: c),
        ),
      ),
    );
  }

  Future<void> _continue() async {
    final c = _controller!;
    if (_checking || !c.hasSelection) return;
    setState(() => _checking = true);
    final removed = await c.prepareCheckout();
    if (!mounted) return;
    setState(() => _checking = false);

    if (removed.isNotEmpty) {
      showAppSnack(
        context,
        removed.length == 1
            ? 'One of your seats was just taken, so we removed it.'
            : '${removed.length} of your seats were just taken, so we removed them.',
        error: true,
      );
      return;
    }
    final draft = c.draft;
    if (draft == null) return;
    await Navigator.of(context).pushNamed(AppRoutes.checkout, arguments: draft);
    // Back from checkout: refresh, so seats taken meanwhile show as taken.
    if (mounted) unawaited(c.load());
  }

  @override
  Widget build(BuildContext context) {
    final c = _controller!;
    final theme = Theme.of(context);
    return GradientBackground(
      showOrbs: false,
      child: Scaffold(
        backgroundColor: Colors.transparent,
        body: SafeArea(
          bottom: false,
          child: Column(
            children: <Widget>[
              Padding(
                padding: const EdgeInsets.fromLTRB(8, 8, 20, 0),
                child: Row(
                  children: <Widget>[
                    IconButton(
                      tooltip: 'Back',
                      icon: const Icon(Icons.arrow_back_rounded),
                      onPressed: () => Navigator.of(context).maybePop(),
                    ),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Text(
                            widget.match.title,
                            style: theme.textTheme.titleLarge,
                            overflow: TextOverflow.ellipsis,
                          ),
                          Text(
                            Fmt.dateTime(widget.match.kickoff),
                            style: theme.textTheme.bodySmall,
                          ),
                        ],
                      ),
                    ),
                    ListenableBuilder(
                      listenable: c,
                      builder: (context, _) => TextButton(
                        onPressed: c.hasSelection ? c.clear : null,
                        child: const Text('Clear'),
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: ListenableBuilder(
                  listenable: c,
                  builder: (context, _) => _content(context, c),
                ),
              ),
            ],
          ),
        ),
        bottomNavigationBar: SelectionBar(
          controller: c,
          label: 'Continue',
          loading: _checking,
          onPressed: () => unawaited(_continue()),
        ),
      ),
    );
  }

  Widget _content(BuildContext context, SeatSelectionController c) {
    switch (c.state) {
      case LoadState.idle:
      case LoadState.loading:
        // Scrollable only so the placeholder can never overflow a short screen.
        return const SingleChildScrollView(
          physics: NeverScrollableScrollPhysics(),
          padding: EdgeInsets.fromLTRB(20, 20, 20, 0),
          child: Column(
            children: <Widget>[
              SkeletonBox(height: 400, radius: 36),
              SizedBox(height: 16),
              SkeletonBox(height: 60, radius: 20),
            ],
          ),
        );
      case LoadState.error:
        return EmptyState(
          icon: Icons.event_seat_outlined,
          title: 'Could not load seats',
          message: 'Please check your connection and try again.',
          action: FilledButton(
            onPressed: () => unawaited(c.load()),
            child: const Text('Try again'),
          ),
        );
      case LoadState.loaded:
        break;
    }

    final theme = Theme.of(context);
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
      children: <Widget>[
        FadeSlideIn(
          child: Text('Choose a stand', style: theme.textTheme.titleMedium),
        ),
        const SizedBox(height: 4),
        Text(
          'Tap a stand to see its seats. You can pick up to ${c.maxSeats} seats.',
          style: theme.textTheme.bodySmall,
        ),
        const SizedBox(height: 14),
        FadeSlideIn(
          delay: const Duration(milliseconds: 120),
          child: StadiumMap(controller: c, onOpenStand: _openStand),
        ),
        const SizedBox(height: 16),
        _PriceLegend(match: widget.match),
        _SelectedSeats(controller: c),
      ],
    );
  }
}

class _PriceLegend extends StatelessWidget {
  const _PriceLegend({required this.match});

  final FootballMatch match;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Wrap(
      alignment: WrapAlignment.center,
      spacing: 16,
      runSpacing: 8,
      children: <Widget>[
        for (final tier in TicketTier.values)
          Row(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Container(
                width: 12,
                height: 12,
                decoration: BoxDecoration(
                  color: tierColor(tier),
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 6),
              Text(
                '${tier.label} ${Fmt.money(match.priceFor(tier))}',
                style: theme.textTheme.bodySmall,
              ),
            ],
          ),
      ],
    );
  }
}

/// Chips for every picked seat; tap the x to remove one.
class _SelectedSeats extends StatelessWidget {
  const _SelectedSeats({required this.controller});

  final SeatSelectionController controller;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = context.palette;
    final ids = controller.selectedIds;
    return AnimatedSize(
      duration: const Duration(milliseconds: 250),
      curve: Curves.easeOut,
      alignment: Alignment.topCenter,
      child: ids.isEmpty
          ? const SizedBox(width: double.infinity)
          : Padding(
              padding: const EdgeInsets.only(top: 22),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text('Your seats', style: theme.textTheme.titleMedium),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: <Widget>[
                      for (final id in ids) _chip(context, id, palette),
                    ],
                  ),
                ],
              ),
            ),
    );
  }

  Widget _chip(BuildContext context, String id, AppPalette palette) {
    final ref = StadiumLayout.parse(id);
    if (ref == null) return const SizedBox.shrink();
    return InputChip(
      key: ValueKey<String>(id),
      label: Text('${ref.stand.name} · ${ref.shortLabel}'),
      avatar: Icon(
        tierIcon(ref.stand.tier),
        size: 16,
        color: tierColor(ref.stand.tier),
      ),
      onDeleted: () => controller.toggle(id),
      deleteButtonTooltipMessage: 'Remove seat ${ref.shortLabel}',
      side: BorderSide(color: palette.outline),
    );
  }
}
