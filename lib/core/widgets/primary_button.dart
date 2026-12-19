import 'package:flutter/material.dart';

import '../theme/app_palette.dart';
import 'pressable.dart';

/// The main call-to-action button: gradient pill with a loading state.
class PrimaryButton extends StatelessWidget {
  const PrimaryButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.loading = false,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final bool loading;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final enabled = onPressed != null && !loading;

    return Semantics(
      button: true,
      enabled: enabled,
      label: label,
      child: ExcludeSemantics(
        child: Pressable(
          onTap: enabled ? onPressed : null,
          haptic: true,
          radius: enabled ? 18 : null,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 220),
            curve: Curves.easeOut,
            height: 56,
            width: double.infinity,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              gradient: enabled || loading
                  ? LinearGradient(
                      colors: <Color>[palette.buttonStart, palette.buttonEnd],
                    )
                  : null,
              color: enabled || loading ? null : palette.outline,
              borderRadius: BorderRadius.circular(18),
              boxShadow: enabled
                  ? <BoxShadow>[
                      BoxShadow(
                        color: palette.buttonStart.withValues(alpha: 0.30),
                        blurRadius: 18,
                        offset: const Offset(0, 8),
                      ),
                    ]
                  : const <BoxShadow>[],
            ),
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 200),
              child: loading
                  ? SizedBox(
                      key: const ValueKey<String>('loading'),
                      width: 22,
                      height: 22,
                      child: CircularProgressIndicator(
                        strokeWidth: 2.4,
                        color: palette.onButton,
                      ),
                    )
                  : Row(
                      key: const ValueKey<String>('label'),
                      mainAxisSize: MainAxisSize.min,
                      children: <Widget>[
                        if (icon != null) ...<Widget>[
                          Icon(
                            icon,
                            size: 20,
                            color: enabled ? palette.onButton : palette.muted,
                          ),
                          const SizedBox(width: 10),
                        ],
                        Text(
                          label,
                          style: TextStyle(
                            fontFamily: 'Poppins',
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 0.2,
                            color: enabled ? palette.onButton : palette.muted,
                          ),
                        ),
                      ],
                    ),
            ),
          ),
        ),
      ),
    );
  }
}
