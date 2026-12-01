import 'package:flutter/material.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_spacing.dart';
import '../../../../core/constants/app_text_styles.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../shared/widgets/app_card.dart';
import '../../../../shared/widgets/icon_badge.dart';
import '../../../food_logging/domain/food_models.dart';

class MealCard extends StatelessWidget {
  const MealCard({super.key, required this.entry, required this.onDelete});

  final FoodLogEntry entry;
  final VoidCallback onDelete;

  IconData _mealIcon(MealType type) => switch (type) {
    MealType.breakfast => Icons.wb_sunny_outlined,
    MealType.lunch => Icons.lunch_dining_outlined,
    MealType.dinner => Icons.nights_stay_outlined,
    MealType.snack => Icons.bakery_dining_outlined,
  };

  @override
  Widget build(BuildContext context) {
    return AppCard(
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Row(
        children: [
          IconBadge(
            icon: _mealIcon(entry.mealType),
            backgroundColor: AppColors.primaryTint,
            foregroundColor: AppColors.primaryDeep,
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        entry.mealType.labelId,
                        overflow: TextOverflow.ellipsis,
                        style: AppTextStyles.label(
                          color: AppColors.primaryDeep,
                        ),
                      ),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Text(
                      AppFormatters.shortTime(entry.loggedAt),
                      style: AppTextStyles.bodySm(),
                    ),
                  ],
                ),
                const SizedBox(height: 2),
                Text(
                  entry.rawInputText,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.titleSm(),
                ),
                const SizedBox(height: 2),
                Text(
                  'K ${AppFormatters.grams(entry.totalCarbsG)}  P ${AppFormatters.grams(entry.totalProteinG)}  L ${AppFormatters.grams(entry.totalFatG)}',
                  style: AppTextStyles.bodySm(),
                ),
              ],
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                AppFormatters.kcal(entry.totalCalories),
                style: AppTextStyles.titleSm(),
              ),
              IconButton(
                tooltip: 'Hapus catatan makan',
                padding: EdgeInsets.zero,
                visualDensity: VisualDensity.compact,
                constraints: const BoxConstraints(minWidth: 36, minHeight: 36),
                icon: const Icon(
                  Icons.delete_outline_rounded,
                  color: AppColors.textSecondary,
                  size: 18,
                ),
                onPressed: onDelete,
              ),
            ],
          ),
        ],
      ),
    );
  }
}
