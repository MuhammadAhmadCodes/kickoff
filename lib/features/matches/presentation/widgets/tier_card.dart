import 'package:flutter/material.dart';

import '../../../../core/theme/app_palette.dart';
import '../../../../core/utils/formatters.dart';
import '../../domain/ticket_tier.dart';
import '../../../../core/widgets/hover_lift.dart';

/// Accent colour used for a ticket tier everywhere (cards, seat map legend).
Color tierColor(TicketTier tier) {
  switch (tier) {
    case TicketTier.vip:
      return const Color(0xFFE9B949);
    case TicketTier.premium:
      return const Color(0xFF3FB8AE);
    case TicketTier.standard:
      return const Color(0xFF8CCB4A);
    case TicketTier.economy:
      return const Color(0xFF7A8CA3);
  }
}

IconData tierIcon(TicketTier tier) {
  switch (tier) {
    case TicketTier.vip:
      return Icons.workspace_premium_rounded;
    case TicketTier.premium:
      return Icons.weekend_rounded;
    case TicketTier.standard:
      return Icons.event_seat_rounded;
    case TicketTier.economy:
      return Icons.groups_rounded;
  }
}

class TierCard extends StatelessWidget {
  const TierCard({super.key, required this.tier, required this.price});

  final TicketTier tier;
  final int price;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = context.palette;
    final color = tierColor(tier);
    return HoverLift(
      radius: 22,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: theme.colorScheme.surface,
          borderRadius: BorderRadius.circular(22),
          border: Border.all(color: palette.outline),
        ),
        child: Row(
          children: <Widget>[
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.16),
                shape: BoxShape.circle,
              ),
              child: Icon(tierIcon(tier), color: color, size: 26),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(tier.label, style: theme.textTheme.titleMedium),
                  const SizedBox(height: 2),
                  Text(tier.description, style: theme.textTheme.bodySmall),
                ],
              ),
            ),
            const SizedBox(width: 10),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: <Widget>[
                Text(
                  Fmt.money(price),
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: theme.colorScheme.primary,
                  ),
                ),
                Text('per ticket', style: theme.textTheme.bodySmall),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
