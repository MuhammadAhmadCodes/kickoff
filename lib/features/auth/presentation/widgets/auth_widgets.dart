import 'package:flutter/material.dart';

import '../../../../core/theme/app_palette.dart';

/// Round gradient badge shared by the login and sign-up pages. It carries a
/// [Hero] so it glides between the two pages instead of cutting.
class AuthMark extends StatelessWidget {
  const AuthMark({super.key});

  static const String heroTag = 'auth-mark';

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Hero(
      tag: heroTag,
      child: Container(
        width: 68,
        height: 68,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: <Color>[palette.buttonStart, palette.buttonEnd],
          ),
          boxShadow: <BoxShadow>[
            BoxShadow(
              color: palette.buttonStart.withValues(alpha: 0.35),
              blurRadius: 22,
              offset: const Offset(0, 10),
            ),
          ],
        ),
        child: Icon(
          Icons.sports_soccer_rounded,
          size: 36,
          color: palette.onButton,
        ),
      ),
    );
  }
}

class AuthHeader extends StatelessWidget {
  const AuthHeader({super.key, required this.title, required this.subtitle});

  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        const AuthMark(),
        const SizedBox(height: 28),
        Text(title, style: theme.textTheme.headlineMedium),
        const SizedBox(height: 8),
        Text(
          subtitle,
          style: theme.textTheme.bodyMedium?.copyWith(
            color: context.palette.muted,
          ),
        ),
      ],
    );
  }
}

/// "New here? Create account" style footer link.
class AuthSwitchRow extends StatelessWidget {
  const AuthSwitchRow({
    super.key,
    required this.prompt,
    required this.action,
    required this.onTap,
  });

  final String prompt;
  final String action;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: <Widget>[
        Text(
          prompt,
          style: theme.textTheme.bodyMedium?.copyWith(
            color: context.palette.muted,
          ),
        ),
        TextButton(
          onPressed: onTap,
          child: Text(
            action,
            style: TextStyle(
              fontWeight: FontWeight.w700,
              color: theme.colorScheme.primary,
            ),
          ),
        ),
      ],
    );
  }
}
