import 'dart:async';

import 'package:flutter/material.dart';

import '../../../app/app_scope.dart';
import '../../../core/routing/app_routes.dart';
import '../../../core/theme/app_palette.dart';
import '../../../core/widgets/fade_slide_in.dart';
import '../../../core/widgets/hover_lift.dart';

/// "Profile" tab: account details, settings entry and sign out.
class ProfileTab extends StatelessWidget {
  const ProfileTab({super.key});

  Future<void> _confirmSignOut(BuildContext context) async {
    final deps = AppScope.of(context);
    final auth = deps.auth;
    final navigator = Navigator.of(context);
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Sign out?'),
        content: const Text('You can sign back in at any time.'),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Sign out'),
          ),
        ],
      ),
    );
    if (ok != true) return;
    await auth.signOut();
    deps.tickets.clear();
    unawaited(
      navigator.pushNamedAndRemoveUntil(AppRoutes.login, (route) => false),
    );
  }

  @override
  Widget build(BuildContext context) {
    final deps = AppScope.of(context);
    final theme = Theme.of(context);
    final palette = context.palette;
    return SafeArea(
      bottom: false,
      child: ListenableBuilder(
        listenable: deps.auth,
        builder: (context, _) {
          final user = deps.auth.user;
          return ListView(
            padding: const EdgeInsets.fromLTRB(24, 16, 24, 24),
            children: <Widget>[
              Text('Profile', style: theme.textTheme.headlineMedium),
              const SizedBox(height: 24),
              FadeSlideIn(
                child: HoverLift(
                  radius: 26,
                  child: Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: theme.colorScheme.surface,
                      borderRadius: BorderRadius.circular(26),
                      border: Border.all(color: palette.outline),
                    ),
                    child: Row(
                      children: <Widget>[
                        CircleAvatar(
                          radius: 34,
                          backgroundColor: theme.colorScheme.primary,
                          child: Text(
                            user?.initials ?? '?',
                            style: TextStyle(
                              fontFamily: 'Poppins',
                              fontSize: 22,
                              fontWeight: FontWeight.w700,
                              color: theme.colorScheme.onPrimary,
                            ),
                          ),
                        ),
                        const SizedBox(width: 18),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: <Widget>[
                              Text(
                                user?.name ?? 'Guest',
                                style: theme.textTheme.titleLarge,
                                overflow: TextOverflow.ellipsis,
                              ),
                              const SizedBox(height: 4),
                              Text(
                                user?.email ?? '',
                                style: theme.textTheme.bodySmall,
                                overflow: TextOverflow.ellipsis,
                              ),
                              if ((user?.phone ?? '').isNotEmpty)
                                Text(
                                  user!.phone,
                                  style: theme.textTheme.bodySmall,
                                ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 20),
              FadeSlideIn(
                delay: const Duration(milliseconds: 100),
                child: HoverLift(
                  radius: 24,
                  child: Container(
                    decoration: BoxDecoration(
                      color: theme.colorScheme.surface,
                      borderRadius: BorderRadius.circular(24),
                      border: Border.all(color: palette.outline),
                    ),
                    child: Column(
                      children: <Widget>[
                        ListTile(
                          leading: const Icon(Icons.settings_rounded),
                          title: const Text('Settings'),
                          trailing: const Icon(Icons.chevron_right_rounded),
                          onTap: () => unawaited(
                            Navigator.of(context).pushNamed(AppRoutes.settings),
                          ),
                        ),
                        Divider(height: 1, color: palette.outline),
                        ListTile(
                          leading: Icon(
                            Icons.logout_rounded,
                            color: palette.danger,
                          ),
                          title: Text(
                            'Sign out',
                            style: TextStyle(color: palette.danger),
                          ),
                          onTap: () => unawaited(_confirmSignOut(context)),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
