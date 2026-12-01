import 'package:flutter/material.dart';

import '../../core/constants/app_colors.dart';
import '../../core/constants/app_spacing.dart';

class CircleIconButton extends StatelessWidget {
  const CircleIconButton({
    super.key,
    required this.icon,
    required this.semanticLabel,
    required this.onPressed,
    this.backgroundColor = AppColors.surface,
    this.foregroundColor = AppColors.textPrimary,
    this.borderColor = AppColors.outline,
  });

  final IconData icon;
  final String semanticLabel;
  final VoidCallback? onPressed;
  final Color backgroundColor;
  final Color foregroundColor;
  final Color borderColor;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: semanticLabel,
      child: Tooltip(
        message: semanticLabel,
        child: SizedBox(
          width: AppSpacing.xxxxl + AppSpacing.sm,
          height: AppSpacing.xxxxl + AppSpacing.sm,
          child: Material(
            color: backgroundColor,
            shape: CircleBorder(side: BorderSide(color: borderColor)),
            child: InkWell(
              onTap: onPressed,
              customBorder: const CircleBorder(),
              child: Icon(icon, color: foregroundColor, size: 22),
            ),
          ),
        ),
      ),
    );
  }
}
