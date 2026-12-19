import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_palette.dart';
import '../../domain/standings.dart';

/// A team's last results as coloured dots (or W/D/L tiles when [letters]).
class FormDots extends StatelessWidget {
  const FormDots({
    super.key,
    required this.form,
    this.size = 10,
    this.letters = false,
  });

  final List<FormResult> form;
  final double size;
  final bool letters;

  Color _color(AppPalette palette, FormResult result) {
    switch (result) {
      case FormResult.win:
        return palette.success;
      case FormResult.draw:
        return AppColors.gold;
      case FormResult.loss:
        return palette.danger;
    }
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final description = form.map((r) => r.letter).join(' ');
    return Semantics(
      label: 'Recent form: $description',
      child: ExcludeSemantics(
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            for (var i = 0; i < form.length; i++) ...<Widget>[
              if (i > 0) SizedBox(width: letters ? 6 : 4),
              if (letters)
                Container(
                  width: 26,
                  height: 26,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: _color(palette, form[i]).withValues(alpha: 0.18),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(
                      color: _color(palette, form[i]).withValues(alpha: 0.6),
                    ),
                  ),
                  child: Text(
                    form[i].letter,
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: _color(palette, form[i]),
                    ),
                  ),
                )
              else
                Container(
                  width: size,
                  height: size,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: _color(palette, form[i]),
                  ),
                ),
            ],
          ],
        ),
      ),
    );
  }
}
