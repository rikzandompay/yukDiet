import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:yukdiet/core/constants/nutrition_constants.dart';
import 'package:yukdiet/core/utils/nutrition_calculator.dart';
import 'package:yukdiet/features/dashboard/domain/dashboard_summary.dart';
import 'package:yukdiet/features/dashboard/presentation/dashboard_controller.dart';
import 'package:yukdiet/features/food_logging/domain/food_models.dart';
import 'package:yukdiet/features/food_logging/presentation/food_logging_controller.dart';
import 'package:yukdiet/features/food_logging/presentation/food_preview_screen.dart';
import 'package:yukdiet/features/onboarding/domain/daily_target.dart';
import 'package:yukdiet/features/onboarding/domain/user_profile.dart';

class _FakeFoodLoggingController extends FoodLoggingController {
  @override
  FoodLoggingState build() {
    return FoodLoggingState(
      draftResult: AiFoodAnalysisResult(
        mealType: MealType.lunch,
        rawText: 'Dada ayam bakar',
        items: [
          FoodItemDraft.fromJson({
            'name': 'Dada Ayam Bakar',
            'portionDesc': '1 potong',
            'cookingMethod': 'Bakar',
            'calories': 200,
            'carbsG': 0.0,
            'proteinG': 30.0,
            'fatG': 8.0,
          }),
          FoodItemDraft.fromJson({
            'name': 'Kopi Susu',
            'portionDesc': '1 gelas (200ml)',
            'cookingMethod': 'Minuman',
            'calories': 120,
            'carbsG': 18.0,
            'proteinG': 2.0,
            'fatG': 5.0,
          }),
        ],
        adjustmentAdvice: 'Kombinasi protein bagus.',
        quotaWarning: false,
        remainingAiQuota: 19,
        fromCache: false,
      ),
    );
  }
}

class _FakeDashboardController extends DashboardController {
  @override
  Future<DashboardSummary> build() async {
    return DashboardSummary(
      profile: UserProfile(
        userId: 'u1',
        fullName: 'Rikzan',
        gender: Gender.male,
        birthDate: DateTime(1998, 5, 14),
        heightCm: 170,
        currentWeightKg: 68,
        targetWeightKg: 62,
        lastCalibratedKg: 68,
        activityLevel: ActivityLevel.moderate,
        timezone: 'Asia/Jakarta',
      ),
      target: const DailyTarget(
        id: 't1',
        bmr: 1600,
        tdee: 2480,
        targetCalories: 1980,
        targetCarbsG: 198,
        targetProteinG: 149,
        targetFatG: 66,
        targetWaterMl: 2244,
      ),
      date: '2026-06-03',
      consumedCalories: 400,
      consumedCarbsG: 40,
      consumedProteinG: 30,
      consumedFatG: 10,
      waterMl: 500,
      streakDays: 3,
      quotaWarning: false,
      loggedDatesWeek: const ['2026-06-03'],
      foodLogs: const [],
      workoutLogsWeek: const [],
      remainingAiQuota: 19,
    );
  }
}

void main() {
  setUpAll(() async {
    GoogleFonts.config.allowRuntimeFetching = false;
    await initializeDateFormatting('id_ID', null);
  });

  testWidgets(
    'FoodPreviewScreen hides cooking method chips and scales portion client-side',
    (tester) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            foodLoggingControllerProvider.overrideWith(
              _FakeFoodLoggingController.new,
            ),
            dashboardControllerProvider.overrideWith(
              _FakeDashboardController.new,
            ),
          ],
          child: const MaterialApp(home: FoodPreviewScreen()),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Dada Ayam Bakar'), findsOneWidget);
      expect(find.text('Kopi Susu'), findsOneWidget);
      expect(find.text('200 kkal'), findsWidgets);

      for (final methodLabel in [
        'Kukus',
        'Rebus',
        'Bakar',
        'Tumis',
        'Goreng',
      ]) {
        expect(find.text(methodLabel), findsNothing);
      }

      await tester.tap(find.text('2x').first);
      await tester.pumpAndSettle();
      expect(find.text('400 kkal'), findsWidgets);

      await tester.scrollUntilVisible(
        find.text(NutritionConstants.medicalDisclaimer),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text(NutritionConstants.medicalDisclaimer), findsOneWidget);
    },
  );
}
