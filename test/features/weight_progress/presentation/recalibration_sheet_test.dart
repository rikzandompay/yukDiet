import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:yukdiet/features/onboarding/domain/daily_target.dart';
import 'package:yukdiet/features/weight_progress/presentation/weight_screen.dart';

void main() {
  setUpAll(() async {
    GoogleFonts.config.allowRuntimeFetching = false;
    await initializeDateFormatting('id_ID', null);
  });

  testWidgets(
    'RecalibrationSheet triggers confirm and 7-day snooze callbacks',
    (tester) async {
      var confirmed = false;
      var snoozed = false;

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: RecalibrationSheet(
              newWeightKg: 66,
              proposedTarget: const DailyTarget(
                id: 't1',
                bmr: 1580,
                tdee: 2450,
                targetCalories: 1950,
                targetCarbsG: 195,
                targetProteinG: 146,
                targetFatG: 65,
                targetWaterMl: 2178,
              ),
              onConfirm: () => confirmed = true,
              onSnooze: () => snoozed = true,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.textContaining('66 kg'), findsOneWidget);
      expect(find.textContaining('1.950 kkal'), findsOneWidget);

      await tester.tap(find.text('Perbarui Target'));
      await tester.tap(find.text('Ingatkan 7 Hari Lagi'));
      expect(confirmed, isTrue);
      expect(snoozed, isTrue);
    },
  );
}
