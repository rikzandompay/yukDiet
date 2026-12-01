import 'package:flutter/material.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_spacing.dart';
import '../../../../core/constants/app_text_styles.dart';
import '../../../../core/utils/formatters.dart';

class MacroBar extends StatelessWidget {
  const MacroBar({
    super.key,
    required this.label,
    required this.consumedG,
    required this.targetG,
    required this.color,
    required this.tint,
  });

  final String label;
  final double consumedG;
  final int targetG;
  final Color color;
  final Color tint;

  @override
  Widget build(BuildContext context) {
    final safeTarget = targetG <= 0 ? 1 : targetG;
    final ratio = (consumedG / safeTarget).clamp(0.0, 1.0);
    final exceeded = consumedG > targetG && targetG > 0;
    final barColor = exceeded ? AppColors.danger : color;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: AppTextStyles.label(color: AppColors.textPrimary)),
        const SizedBox(height: AppSpacing.xs),
        ClipRRect(
          borderRadius: BorderRadius.circular(AppRadius.full),
          child: SizedBox(
            height: 8,
            child: LinearProgressIndicator(
              value: ratio,
              backgroundColor: tint,
              color: barColor,
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.xs),
        Text(
          '${AppFormatters.integer(consumedG)} / ${AppFormatters.integer(targetG)} g',
          style: AppTextStyles.bodySm(),
        ),
      ],
    );
  }
}
