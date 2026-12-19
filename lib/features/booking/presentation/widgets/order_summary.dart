import 'package:flutter/material.dart';

import '../../../../core/theme/app_palette.dart';
import '../../../../core/utils/formatters.dart';
import '../../../matches/domain/ticket_tier.dart';
import '../../../matches/presentation/widgets/team_crest.dart';
import '../../../matches/presentation/widgets/tier_card.dart';
import '../../../seats/domain/stadium_layout.dart';
import '../checkout_controller.dart';
import '../../../../core/widgets/hover_lift.dart';

/// Match, seats and price breakdown shown above the payment form.
class OrderSummary extends StatelessWidget {
  const OrderSummary({super.key, required this.controller});

  final CheckoutController controller;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = context.palette;
    final match = controller.draft.match;

    // Group seats by ticket category: "2 x Premium".
    final byTier = <TicketTier, List<String>>{};
    for (final id in controller.draft.seatIds) {
      final ref = StadiumLayout.parse(id);
      if (ref == null) continue;
      byTier
          .putIfAbsent(ref.stand.tier, () => <String>[])
          .add('${ref.stand.name} ${ref.shortLabel}');
    }

    return HoverLift(
      radius: 24,
      child: Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: theme.colorScheme.surface,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: palette.outline),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Row(
              children: <Widget>[
                SizedBox.square(
                  dimension: 40,
                  child: TeamCrest(team: match.home),
                ),
                const SizedBox(width: 6),
                SizedBox.square(
                  dimension: 40,
                  child: TeamCrest(team: match.away),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        match.title,
                        style: theme.textTheme.titleMedium,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                      Text(
                        Fmt.dateTime(match.kickoff),
                        style: theme.textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
              ],
            ),
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 14),
              child: Divider(height: 1, color: palette.outline),
            ),
            for (final tier in TicketTier.values)
              if (byTier[tier] case final labels?)
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Icon(tierIcon(tier), size: 20, color: tierColor(tier)),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Text(
                              '${labels.length} × ${tier.label}',
                              style: theme.textTheme.titleMedium,
                            ),
                            Text(
                              labels.join(', '),
                              style: theme.textTheme.bodySmall,
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        Fmt.money(labels.length * match.priceFor(tier)),
                        style: theme.textTheme.titleMedium,
                      ),
                    ],
                  ),
                ),
            Divider(height: 1, color: palette.outline),
            const SizedBox(height: 12),
            _Line(label: 'Subtotal', value: Fmt.money(controller.subtotal)),
            const SizedBox(height: 6),
            _Line(label: 'Service fee', value: Fmt.money(controller.fee)),
            const SizedBox(height: 12),
            Row(
              children: <Widget>[
                Text('Total', style: theme.textTheme.titleLarge),
                const Spacer(),
                Text(
                  Fmt.money(controller.total),
                  style: theme.textTheme.titleLarge?.copyWith(
                    color: theme.colorScheme.primary,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _Line extends StatelessWidget {
  const _Line({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final style = Theme.of(context).textTheme.bodySmall;
    return Row(
      children: <Widget>[
        Text(label, style: style),
        const Spacer(),
        Text(value, style: style),
      ],
    );
  }
}
