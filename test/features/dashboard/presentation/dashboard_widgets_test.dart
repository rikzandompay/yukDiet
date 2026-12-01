import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:yukdiet/core/constants/app_colors.dart';
import 'package:yukdiet/features/dashboard/presentation/widgets/calorie_ring.dart';
import 'package:yukdiet/features/dashboard/presentation/widgets/macro_bar.dart';
import 'package:yukdiet/features/dashboard/presentation/widgets/week_strip.dart';

void main() {
  setUpAll(() async {
    GoogleFonts.config.allowRuntimeFetching = false;
    await initializeDateFormatting('id_ID', null);
  });

  testWidgets('CalorieRing renders remaining and exceeded states', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: CalorieRing(consumedCalories: 1300, targetCalories: 1800),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Sisa hari ini'), findsOneWidget);
    expect(find.text('500'), findsOneWidget);

    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: CalorieRing(consumedCalories: 2000, targetCalories: 1800),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Melebihi'), findsOneWidget);
    expect(find.text('200'), findsOneWidget);
  });

  testWidgets('MacroBar and WeekStrip render and select dates cleanly', (
    tester,
  ) async {
    DateTime? selected;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Column(
            children: [
              const MacroBar(
                label: 'Protein',
                consumedG: 60,
                targetG: 120,
                color: AppColors.protein,
                tint: AppColors.proteinTint,
              ),
              WeekStrip(
                selectedDate: DateTime(2026, 6, 3),
                loggedDates: const ['2026-06-03'],
                onSelectDate: (d) => selected = d,
              ),
            ],
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Protein'), findsOneWidget);
    expect(find.text('60 / 120 g'), findsOneWidget);
    expect(find.text('Sen'), findsOneWidget);

    await tester.tap(find.text('Sen'));
    expect(selected, DateTime(2026, 6, 1));
  });
}
