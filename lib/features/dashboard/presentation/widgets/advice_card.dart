import 'package:flutter/material.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_spacing.dart';
import '../../../../core/constants/app_text_styles.dart';
import '../../../../shared/widgets/app_card.dart';

class AdviceCard extends StatelessWidget {
  const AdviceCard({super.key, required this.advice});

  final String advice;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      color: AppColors.primaryTint,
      borderColor: AppColors.primarySoft,
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(
            Icons.auto_awesome_outlined,
            color: AppColors.primaryDeep,
            size: 20,
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Saran AI Hari Ini',
                  style: AppTextStyles.label(color: AppColors.primaryDeep),
                ),
                const SizedBox(height: 2),
                Text(
                  advice,
                  style: AppTextStyles.bodySm(color: AppColors.textPrimary),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
