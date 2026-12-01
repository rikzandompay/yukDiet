import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:yukdiet/core/constants/nutrition_constants.dart';
import 'package:yukdiet/core/utils/nutrition_calculator.dart';
import 'package:yukdiet/features/dashboard/domain/dashboard_summary.dart';
import 'package:yukdiet/features/dashboard/presentation/dashboard_controller.dart';
import 'package:yukdiet/features/onboarding/domain/daily_target.dart';
import 'package:yukdiet/features/onboarding/domain/user_profile.dart';
import 'package:yukdiet/features/workouts/domain/workout_models.dart';
import 'package:yukdiet/features/workouts/presentation/workout_controller.dart';
import 'package:yukdiet/features/workouts/presentation/workout_screen.dart';

class _FakeWorkoutController extends WorkoutController {
  @override
  Future<List<WorkoutLogEntry>> build() async => const [];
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
        activityLevel: ActivityLevel.light,
        timezone: 'Asia/Jakarta',
      ),
      target: const DailyTarget(
        id: 't1',
        bmr: 1600,
        tdee: 2200,
        targetCalories: 1700,
        targetCarbsG: 170,
        targetProteinG: 128,
        targetFatG: 57,
        targetWaterMl: 2244,
      ),
      date: '2026-06-03',
      consumedCalories: 0,
      consumedCarbsG: 0,
      consumedProteinG: 0,
      consumedFatG: 0,
      waterMl: 0,
      streakDays: 0,
      quotaWarning: false,
      loggedDatesWeek: const [],
      foodLogs: const [],
      workoutLogsWeek: const [],
      remainingAiQuota: 20,
    );
  }
}

void main() {
  setUpAll(() async {
    GoogleFonts.config.allowRuntimeFetching = false;
    await initializeDateFormatting('id_ID', null);
  });

  testWidgets('WorkoutScreen shows tailored workouts and filters by category', (
    tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          workoutControllerProvider.overrideWith(_FakeWorkoutController.new),
          dashboardControllerProvider.overrideWith(
            _FakeDashboardController.new,
          ),
        ],
        child: const MaterialApp(home: WorkoutScreen()),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Rekomendasi Olahraga'), findsOneWidget);
    expect(find.text('Jalan Cepat'), findsOneWidget);
    expect(
      find.text(NutritionConstants.workoutAntiDoubleCountNote),
      findsOneWidget,
    );

    await tester.tap(find.text('Kardio').first);
    await tester.pumpAndSettle();

    expect(find.text('Jalan Cepat'), findsOneWidget);
    expect(find.text('Latihan Beban Tubuh Dasar'), findsNothing);
  });
}
