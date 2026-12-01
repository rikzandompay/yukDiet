import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_spacing.dart';
import '../../../../core/constants/app_text_styles.dart';
import '../../../../core/utils/formatters.dart';

class CalorieRing extends StatelessWidget {
  const CalorieRing({
    super.key,
    required this.consumedCalories,
    required this.targetCalories,
    this.size = 188,
  });

  final int consumedCalories;
  final int targetCalories;
  final double size;

  @override
  Widget build(BuildContext context) {
    final safeTarget = targetCalories <= 0 ? 1 : targetCalories;
    final ratio = (consumedCalories / safeTarget).clamp(0.0, 1.0);
    final remaining = targetCalories - consumedCalories;
    final exceeded = remaining < 0;
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    final ringColor = exceeded ? AppColors.danger : AppColors.primary;

    return Semantics(
      label: exceeded
          ? 'Kalori melebihi kuota ${AppFormatters.kcal(remaining.abs())}'
          : 'Sisa kuota ${AppFormatters.kcal(remaining)}',
      child: TweenAnimationBuilder<double>(
        tween: Tween(begin: reduceMotion ? ratio : 0, end: ratio),
        duration: reduceMotion
            ? Duration.zero
            : const Duration(milliseconds: 550),
        curve: Curves.easeOutCubic,
        builder: (context, animatedRatio, _) {
          return SizedBox(
            width: size,
            height: size,
            child: Stack(
              alignment: Alignment.center,
              children: [
                CustomPaint(
                  size: Size.square(size),
                  painter: _CalorieRingPainter(
                    progress: animatedRatio,
                    activeColor: ringColor,
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.all(AppSpacing.xxl),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        exceeded ? 'Melebihi' : 'Sisa hari ini',
                        style: AppTextStyles.label(
                          color: exceeded
                              ? AppColors.danger
                              : AppColors.textSecondary,
                        ),
                      ),
                      const SizedBox(height: 2),
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          AppFormatters.integer(remaining.abs()),
                          style: AppTextStyles.displayLg(
                            color: exceeded
                                ? AppColors.danger
                                : AppColors.textPrimary,
                          ),
                        ),
                      ),
                      Text('kkal', style: AppTextStyles.bodySm()),
                    ],
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _CalorieRingPainter extends CustomPainter {
  const _CalorieRingPainter({
    required this.progress,
    required this.activeColor,
  });

  final double progress;
  final Color activeColor;

  @override
  void paint(Canvas canvas, Size size) {
    const strokeWidth = 14.0;
    final center = Offset(size.width / 2, size.height / 2);
    final radius = (size.width - strokeWidth) / 2;

    final trackPaint = Paint()
      ..color = AppColors.surfaceMuted
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round;

    canvas.drawCircle(center, radius, trackPaint);

    if (progress <= 0) return;
    final activePaint = Paint()
      ..color = activeColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round;

    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      -math.pi / 2,
      2 * math.pi * progress,
      false,
      activePaint,
    );
  }

  @override
  bool shouldRepaint(covariant _CalorieRingPainter oldDelegate) {
    return oldDelegate.progress != progress ||
        oldDelegate.activeColor != activeColor;
  }
}
