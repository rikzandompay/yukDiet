import 'package:flutter_test/flutter_test.dart';
import 'package:yukdiet/core/utils/nutrition_calculator.dart';

void main() {
  group('NutritionCalculator', () {
    test('calculates Mifflin-St Jeor reference plan accurately for male', () {
      final plan = NutritionCalculator.calculate(
        gender: Gender.male,
        birthDate: DateTime(1996, 5, 10),
        heightCm: 170,
        weightKg: 70,
        activityLevel: ActivityLevel.moderate,
        today: DateTime(2026, 5, 10),
      );

      // BMR = 10*70 + 6.25*170 - 5*30 + 5 = 700 + 1062.5 - 150 + 5 = 1617.5 -> 1618
      expect(plan.bmr, 1618);
      // TDEE = 1617.5 * 1.55 = 2507.125 -> 2507
      expect(plan.tdee, 2507);
      // Target = 2507.125 - 500 = 2007.125 -> 2007
      expect(plan.targetCalories, 2007);
      expect(plan.hitSafeMinimum, isFalse);
      expect(plan.targetWaterMl, 2450);
    });

    test('enforces safe minimum calories for female', () {
      final plan = NutritionCalculator.calculate(
        gender: Gender.female,
        birthDate: DateTime(1996, 1, 1),
        heightCm: 150,
        weightKg: 45,
        activityLevel: ActivityLevel.sedentary,
        today: DateTime(2026, 6, 1),
      );

      expect(plan.hitSafeMinimum, isTrue);
      expect(plan.targetCalories, 1200);
    });

    test('calculates age accurately around birthday boundary', () {
      final birth = DateTime(1998, 10, 20);
      expect(
        NutritionCalculator.calculateAge(birth, DateTime(2026, 10, 19)),
        27,
      );
      expect(
        NutritionCalculator.calculateAge(birth, DateTime(2026, 10, 20)),
        28,
      );
    });

    test('warns when remaining calories or carbs drop below 20%', () {
      expect(
        NutritionCalculator.shouldWarnQuota(
          targetCalories: 2000,
          consumedCalories: 1850,
          targetCarbsG: 200,
          consumedCarbsG: 100,
        ),
        isTrue,
      );
      expect(
        NutritionCalculator.shouldWarnQuota(
          targetCalories: 2000,
          consumedCalories: 1200,
          targetCarbsG: 200,
          consumedCarbsG: 190,
        ),
        isTrue,
      );
      expect(
        NutritionCalculator.shouldWarnQuota(
          targetCalories: 2000,
          consumedCalories: 1500,
          targetCarbsG: 200,
          consumedCarbsG: 140,
        ),
        isFalse,
      );
    });

    test('handles recalibration threshold and 7-day snooze', () {
      expect(
        NutritionCalculator.needsRecalibration(
          currentWeightKg: 66.0,
          lastCalibratedKg: 68.0,
        ),
        isTrue,
      );
      expect(
        NutritionCalculator.isRecalibrationSnoozed(
          currentDeltaKg: 2.0,
          snoozedDeltaKg: 2.0,
          snoozedAt: DateTime(2026, 5, 1),
          now: DateTime(2026, 5, 5),
        ),
        isTrue,
      );
      expect(
        NutritionCalculator.isRecalibrationSnoozed(
          currentDeltaKg: 2.0,
          snoozedDeltaKg: 2.0,
          snoozedAt: DateTime(2026, 5, 1),
          now: DateTime(2026, 5, 8),
        ),
        isFalse,
      );
    });

    test('estimates workout calories from MET, weight, and duration', () {
      final burned = NutritionCalculator.estimateWorkoutCalories(
        met: 4.3,
        weightKg: 70,
        durationMinutes: 30,
      );
      expect(burned, 151);
    });
  });
}
