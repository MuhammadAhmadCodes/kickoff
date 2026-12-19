import 'package:flutter/material.dart';

import '../../../../core/theme/app_palette.dart';
import '../../../../core/widgets/primary_button.dart';
import '../../domain/match_filters.dart';
import '../matches_controller.dart';

/// Bottom sheet with date, price and team filters. Results update live behind it.
Future<void> showFilterSheet(
  BuildContext context,
  MatchesController controller,
) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    backgroundColor: Theme.of(context).colorScheme.surface,
    builder: (context) => _FilterSheet(controller: controller),
  );
}

class _FilterSheet extends StatelessWidget {
  const _FilterSheet({required this.controller});

  final MatchesController controller;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        return SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(24, 0, 24, 20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Row(
                  children: <Widget>[
                    Text('Filters', style: theme.textTheme.titleLarge),
                    const Spacer(),
                    TextButton(
                      onPressed: controller.activeFilterCount == 0
                          ? null
                          : () {
                              controller
                                ..setDateFilter(DateFilter.any)
                                ..setPriceFilter(PriceFilter.any)
                                ..setTeam(null);
                            },
                      child: const Text('Clear all'),
                    ),
                  ],
                ),
                const _SectionLabel('Date'),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: <Widget>[
                    for (final f in DateFilter.values)
                      _OptionChip(
                        label: f.label,
                        selected: controller.dateFilter == f,
                        onTap: () => controller.setDateFilter(f),
                      ),
                  ],
                ),
                const _SectionLabel('Ticket price'),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: <Widget>[
                    for (final f in PriceFilter.values)
                      _OptionChip(
                        label: f.label,
                        selected: controller.priceFilter == f,
                        onTap: () => controller.setPriceFilter(f),
                      ),
                  ],
                ),
                const _SectionLabel('Team'),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: <Widget>[
                    _OptionChip(
                      label: 'All teams',
                      selected: controller.teamId == null,
                      onTap: () => controller.setTeam(null),
                    ),
                    for (final team in controller.teams)
                      _OptionChip(
                        label: team.name,
                        selected: controller.teamId == team.id,
                        onTap: () => controller.setTeam(team.id),
                      ),
                  ],
                ),
                const SizedBox(height: 24),
                PrimaryButton(
                  label: controller.visible.length == 1
                      ? 'Show 1 match'
                      : 'Show ${controller.visible.length} matches',
                  onPressed: () => Navigator.of(context).pop(),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _SectionLabel extends StatelessWidget {
  const _SectionLabel(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 18, bottom: 10),
      child: Text(
        text,
        style: Theme.of(
          context,
        ).textTheme.titleMedium?.copyWith(color: context.palette.muted),
      ),
    );
  }
}

class _OptionChip extends StatelessWidget {
  const _OptionChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return ChoiceChip(
      label: Text(label),
      selected: selected,
      onSelected: (_) => onTap(),
      showCheckmark: false,
      backgroundColor: scheme.surface,
      selectedColor: scheme.primary.withValues(alpha: 0.16),
      side: BorderSide(
        color: selected ? scheme.primary : context.palette.outline,
      ),
      labelStyle: TextStyle(
        color: selected ? scheme.primary : scheme.onSurface,
        fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
        fontSize: 13,
      ),
    );
  }
}
