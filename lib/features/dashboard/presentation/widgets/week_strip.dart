import 'package:flutter/material.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_spacing.dart';
import '../../../../core/constants/app_text_styles.dart';
import '../../../../core/utils/formatters.dart';

class WeekStrip extends StatelessWidget {
  const WeekStrip({
    super.key,
    required this.selectedDate,
    required this.loggedDates,
    required this.onSelectDate,
  });

  final DateTime selectedDate;
  final List<String> loggedDates;
  final ValueChanged<DateTime> onSelectDate;

  static const _dayLabels = ['Sen', 'Sel', 'Rab', 'Kam', 'Jum', 'Sab', 'Min'];

  @override
  Widget build(BuildContext context) {
    final normalizedSelected = DateTime(
      selectedDate.year,
      selectedDate.month,
      selectedDate.day,
    );
    final monday = normalizedSelected.subtract(
      Duration(days: normalizedSelected.weekday - 1),
    );
    final loggedSet = loggedDates.toSet();

    return Row(
      children: List.generate(7, (index) {
        final day = monday.add(Duration(days: index));
        final iso = AppFormatters.isoDate(day);
        final isSelected = day == normalizedSelected;
        final hasLog = loggedSet.contains(iso);

        return Expanded(
          child: Padding(
            padding: EdgeInsets.only(right: index < 6 ? AppSpacing.xs : 0),
            child: Material(
              color: isSelected ? AppColors.primary : AppColors.surface,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(AppRadius.md),
                side: BorderSide(
                  color: isSelected ? AppColors.primary : AppColors.outline,
                ),
              ),
              child: InkWell(
                borderRadius: BorderRadius.circular(AppRadius.md),
                onTap: () => onSelectDate(day),
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
                  child: Column(
                    children: [
                      Text(
                        _dayLabels[index],
                        style: AppTextStyles.label(
                          color: isSelected
                              ? AppColors.onPrimary
                              : AppColors.textSecondary,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${day.day}',
                        style: AppTextStyles.titleSm(
                          color: isSelected
                              ? AppColors.onPrimary
                              : AppColors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Container(
                        width: 6,
                        height: 6,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: hasLog
                              ? (isSelected
                                    ? AppColors.onPrimary
                                    : AppColors.primaryDeep)
                              : Colors.transparent,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
      }),
    );
  }
}
