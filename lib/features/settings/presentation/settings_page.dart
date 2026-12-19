import 'dart:async';

import 'package:flutter/material.dart';

import '../../../app/app_scope.dart';
import '../../../core/routing/app_routes.dart';
import '../../../core/theme/app_palette.dart';
import '../../../core/theme/theme_controller.dart';
import '../../../core/widgets/fade_slide_in.dart';
import '../../../core/widgets/gradient_background.dart';
import '../domain/reminder_settings.dart';
import '../../../core/widgets/hover_lift.dart';

/// Appearance, reminders and account.
class SettingsPage extends StatelessWidget {
  const SettingsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final deps = AppScope.of(context);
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
                    Text('Settings', style: theme.textTheme.titleLarge),
                  ],
                ),
              ),
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
                  children: <Widget>[
                    FadeSlideIn(
                      child: _Section(
                        title: 'Appearance',
                        child: ListenableBuilder(
                          listenable: deps.theme,
                          builder: (context, _) => Padding(
                            padding: const EdgeInsets.all(16),
                            child: SizedBox(
                              width: double.infinity,
                              child: SegmentedButton<AppThemeMode>(
                                showSelectedIcon: false,
                                segments: const <ButtonSegment<AppThemeMode>>[
                                  ButtonSegment<AppThemeMode>(
                                    value: AppThemeMode.system,
                                    icon: Icon(Icons.brightness_auto_rounded),
                                    label: Text('Auto'),
                                  ),
                                  ButtonSegment<AppThemeMode>(
                                    value: AppThemeMode.light,
                                    icon: Icon(Icons.light_mode_rounded),
                                    label: Text('Light'),
                                  ),
                                  ButtonSegment<AppThemeMode>(
                                    value: AppThemeMode.dark,
                                    icon: Icon(Icons.dark_mode_rounded),
                                    label: Text('Dark'),
                                  ),
                                ],
                                selected: <AppThemeMode>{deps.theme.mode},
                                onSelectionChanged: (s) =>
                                    unawaited(deps.theme.setMode(s.first)),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 20),
                    FadeSlideIn(
                      delay: const Duration(milliseconds: 80),
                      child: _Section(
                        title: 'Reminders',
                        child: ListenableBuilder(
                          listenable: deps.reminders,
                          builder: (context, _) {
                            final settings = deps.reminders.settings;
                            return Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: <Widget>[
                                SwitchListTile(
                                  value: settings.enabled,
                                  onChanged: (v) =>
                                      unawaited(deps.reminders.setEnabled(v)),
                                  title: const Text('Match-day reminders'),
                                  subtitle: const Text(
                                    'Show a reminder in the app shortly before kick-off.',
                                  ),
                                ),
                                AnimatedSize(
                                  duration: const Duration(milliseconds: 250),
                                  curve: Curves.easeOut,
                                  alignment: Alignment.topCenter,
                                  child: settings.enabled
                                      ? Padding(
                                          padding: const EdgeInsets.fromLTRB(
                                            16,
                                            0,
                                            16,
                                            16,
                                          ),
                                          child: Wrap(
                                            spacing: 8,
                                            runSpacing: 8,
                                            children: <Widget>[
                                              for (final lead
                                                  in ReminderLead.values)
                                                ChoiceChip(
                                                  label: Text(lead.label),
                                                  selected:
                                                      settings.lead == lead,
                                                  showCheckmark: false,
                                                  onSelected: (_) => unawaited(
                                                    deps.reminders.setLead(
                                                      lead,
                                                    ),
                                                  ),
                                                ),
                                            ],
                                          ),
                                        )
                                      : const SizedBox(width: double.infinity),
                                ),
                              ],
                            );
                          },
                        ),
                      ),
                    ),
                    const SizedBox(height: 20),
                    FadeSlideIn(
                      delay: const Duration(milliseconds: 160),
                      child: _Section(
                        title: 'Account',
                        child: ListenableBuilder(
                          listenable: deps.auth,
                          builder: (context, _) {
                            final user = deps.auth.user;
                            return ListTile(
                              leading: const Icon(Icons.person_outline_rounded),
                              title: const Text('Edit profile'),
                              subtitle: Text(user?.email ?? ''),
                              trailing: const Icon(Icons.chevron_right_rounded),
                              onTap: () => unawaited(
                                Navigator.of(
                                  context,
                                ).pushNamed(AppRoutes.editProfile),
                              ),
                            );
                          },
                        ),
                      ),
                    ),
                    const SizedBox(height: 20),
                    FadeSlideIn(
                      delay: const Duration(milliseconds: 200),
                      child: _Section(
                        title: 'Database',
                        child: ListTile(
                          leading: Icon(
                            deps.isCloud
                                ? Icons.cloud_done_outlined
                                : Icons.phone_android_rounded,
                          ),
                          title: Text(
                            deps.isCloud
                                ? '${deps.cloud!.label} (online)'
                                : 'This device only',
                          ),
                          subtitle: Text(
                            deps.isCloud
                                ? 'Accounts, bookings, seat availability and the '
                                      'leaderboard are shared live with every fan.'
                                : 'Nothing is shared yet. Set up Firebase (see '
                                      'FIREBASE_SETUP.md) to share seats and the leaderboard.',
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 20),
                    FadeSlideIn(
                      delay: const Duration(milliseconds: 240),
                      child: const _Section(
                        title: 'About',
                        child: ListTile(
                          leading: Icon(Icons.sports_soccer_rounded),
                          title: Text('KickOff'),
                          subtitle: Text(
                            'Version 1.0.0 · Stadium ticket booking, Mobile Computing lab project. '
                            'Payments are simulated and no real money is charged.',
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Section extends StatelessWidget {
  const _Section({required this.title, required this.child});

  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = context.palette;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Padding(
          padding: const EdgeInsets.only(left: 6, bottom: 8),
          child: Text(
            title,
            style: theme.textTheme.titleMedium?.copyWith(color: palette.muted),
          ),
        ),
        HoverLift(
          radius: 24,
          child: Container(
            width: double.infinity,
            decoration: BoxDecoration(
              color: theme.colorScheme.surface,
              borderRadius: BorderRadius.circular(24),
              border: Border.all(color: palette.outline),
            ),
            clipBehavior: Clip.antiAlias,
            child: child,
          ),
        ),
      ],
    );
  }
}
