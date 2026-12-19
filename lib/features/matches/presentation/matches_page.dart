import 'dart:async';

import 'package:flutter/material.dart';

import '../../../app/app_scope.dart';
import '../../../core/routing/app_routes.dart';
import '../../../core/theme/app_palette.dart';
import '../../../core/widgets/empty_state.dart';
import '../../../core/widgets/fade_slide_in.dart';
import '../../../core/widgets/skeleton.dart';
import '../../settings/presentation/widgets/reminder_banner.dart';
import '../domain/football_match.dart';
import 'matches_controller.dart';
import 'widgets/featured_carousel.dart';
import 'widgets/filter_sheet.dart';
import 'widgets/match_card.dart';
import '../../explore/presentation/explore_row.dart';
import '../../explore/presentation/fan_stats_card.dart';

/// "Matches" tab: greeting, search + filters, featured highlights, fixture list.
class MatchesPage extends StatefulWidget {
  const MatchesPage({super.key, required this.onOpenProfile});

  final VoidCallback onOpenProfile;

  @override
  State<MatchesPage> createState() => _MatchesPageState();
}

class _MatchesPageState extends State<MatchesPage> {
  final TextEditingController _search = TextEditingController();

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  void _open(FootballMatch match) {
    unawaited(
      Navigator.of(context).pushNamed(AppRoutes.matchDetails, arguments: match),
    );
  }

  @override
  Widget build(BuildContext context) {
    final deps = AppScope.of(context);
    final controller = deps.matches;
    return SafeArea(
      bottom: false,
      child: ListenableBuilder(
        listenable: Listenable.merge(<Listenable>[controller, deps.auth]),
        builder: (context, _) {
          return RefreshIndicator(
            onRefresh: controller.load,
            child: CustomScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              slivers: <Widget>[
                SliverToBoxAdapter(
                  child: _Header(onOpenProfile: widget.onOpenProfile),
                ),
                const SliverToBoxAdapter(child: ReminderBanner()),
                const SliverToBoxAdapter(
                  child: Padding(
                    padding: EdgeInsets.fromLTRB(20, 4, 20, 0),
                    child: FadeSlideIn(
                      delay: Duration(milliseconds: 80),
                      child: Column(
                        children: <Widget>[
                          FanStatsCard(),
                          SizedBox(height: 12),
                          ExploreRow(),
                        ],
                      ),
                    ),
                  ),
                ),
                SliverToBoxAdapter(
                  child: _SearchRow(controller: controller, search: _search),
                ),
                ..._body(context, controller),
                const SliverToBoxAdapter(child: SizedBox(height: 24)),
              ],
            ),
          );
        },
      ),
    );
  }

  List<Widget> _body(BuildContext context, MatchesController controller) {
    switch (controller.state) {
      case LoadState.idle:
      case LoadState.loading:
        return const <Widget>[_LoadingList()];
      case LoadState.error:
        return <Widget>[
          SliverFillRemaining(
            hasScrollBody: false,
            child: EmptyState(
              icon: Icons.wifi_off_rounded,
              title: 'Something went wrong',
              message: controller.error ?? 'Please try again.',
              action: FilledButton.icon(
                onPressed: () => unawaited(controller.load()),
                icon: const Icon(Icons.refresh_rounded),
                label: const Text('Try again'),
              ),
            ),
          ),
        ];
      case LoadState.loaded:
        break;
    }

    final showFeatured =
        !controller.hasActiveSearchOrFilter && controller.featured.isNotEmpty;
    final matches = controller.visible;
    final now = controller.now;

    return <Widget>[
      if (showFeatured)
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.only(top: 8, bottom: 6),
            child: FadeSlideIn(
              child: FeaturedCarousel(
                matches: controller.featured,
                now: now,
                onOpen: _open,
              ),
            ),
          ),
        ),
      SliverToBoxAdapter(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 18, 24, 12),
          child: Text(
            controller.hasActiveSearchOrFilter
                ? (matches.length == 1
                      ? '1 match found'
                      : '${matches.length} matches found')
                : 'Upcoming matches',
            style: Theme.of(context).textTheme.titleLarge,
          ),
        ),
      ),
      if (matches.isEmpty)
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.only(top: 40),
            child: EmptyState(
              icon: Icons.search_off_rounded,
              title: 'No matches found',
              message: 'Try a different team name or clear your filters.',
              action: OutlinedButton(
                onPressed: () {
                  _search.clear();
                  controller.clearFilters();
                },
                child: const Text('Clear search and filters'),
              ),
            ),
          ),
        )
      else
        SliverList.builder(
          itemCount: matches.length,
          itemBuilder: (context, i) {
            final match = matches[i];
            // Only the first screenful is staggered; later items fade in at once.
            final delay = Duration(milliseconds: i < 5 ? 60 * i : 0);
            return Padding(
              key: ValueKey<String>(match.id),
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
              child: FadeSlideIn(
                delay: delay,
                child: MatchCard(
                  match: match,
                  now: now,
                  onTap: () => _open(match),
                ),
              ),
            );
          },
        ),
    ];
  }
}

class _Header extends StatelessWidget {
  const _Header({required this.onOpenProfile});

  final VoidCallback onOpenProfile;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final user = AppScope.of(context).auth.user;
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 16, 24, 8),
      child: Row(
        children: <Widget>[
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  'Hello, ${user?.firstName ?? 'Fan'}',
                  style: theme.textTheme.headlineMedium,
                ),
                const SizedBox(height: 2),
                Text(
                  'Find your next match day',
                  style: theme.textTheme.bodySmall,
                ),
              ],
            ),
          ),
          Semantics(
            button: true,
            label: 'Open profile',
            child: GestureDetector(
              onTap: onOpenProfile,
              child: CircleAvatar(
                radius: 24,
                backgroundColor: theme.colorScheme.primary,
                child: Text(
                  user?.initials ?? '?',
                  style: TextStyle(
                    fontFamily: 'Poppins',
                    fontWeight: FontWeight.w700,
                    color: theme.colorScheme.onPrimary,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SearchRow extends StatelessWidget {
  const _SearchRow({required this.controller, required this.search});

  final MatchesController controller;
  final TextEditingController search;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = context.palette;
    final count = controller.activeFilterCount;
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 8, 24, 0),
      child: Row(
        children: <Widget>[
          Expanded(
            child: TextField(
              controller: search,
              onChanged: controller.setQuery,
              textInputAction: TextInputAction.search,
              decoration: InputDecoration(
                hintText: 'Search teams or competitions',
                prefixIcon: const Icon(Icons.search_rounded),
                suffixIcon: search.text.isEmpty
                    ? null
                    : IconButton(
                        tooltip: 'Clear search',
                        icon: const Icon(Icons.close_rounded),
                        onPressed: () {
                          search.clear();
                          controller.setQuery('');
                        },
                      ),
              ),
            ),
          ),
          const SizedBox(width: 12),
          Badge(
            isLabelVisible: count > 0,
            label: Text('$count'),
            child: Material(
              color: theme.colorScheme.surface,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
                side: BorderSide(color: palette.outline),
              ),
              child: IconButton(
                tooltip: 'Filters',
                iconSize: 24,
                padding: const EdgeInsets.all(14),
                icon: const Icon(Icons.tune_rounded),
                onPressed: () =>
                    unawaited(showFilterSheet(context, controller)),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _LoadingList extends StatelessWidget {
  const _LoadingList();

  @override
  Widget build(BuildContext context) {
    return SliverPadding(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 0),
      sliver: SliverList.list(
        children: const <Widget>[
          SkeletonBox(height: 204, radius: 28),
          SizedBox(height: 20),
          SkeletonBox(height: 196, radius: 26),
          SizedBox(height: 16),
          SkeletonBox(height: 196, radius: 26),
        ],
      ),
    );
  }
}
