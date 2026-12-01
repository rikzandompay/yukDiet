import 'package:flutter_test/flutter_test.dart';
import 'package:yukdiet/features/food_logging/domain/food_models.dart';

void main() {
  group('FoodItemDraft scaling', () {
    test(
      'scales calories and macros cleanly with portion and cooking method',
      () {
        final draft = FoodItemDraft.fromJson({
          'name': 'Dada Ayam',
          'portionDesc': '1 potong',
          'cookingMethod': 'Bakar',
          'calories': 200,
          'carbsG': 0.0,
          'proteinG': 30.0,
          'fatG': 8.0,
        });

        expect(draft.scaledCalories, 200);

        final doubled = draft.copyWith(portionMultiplier: 1.5);
        expect(doubled.scaledCalories, 300);
        expect(doubled.scaledProteinG, 45.0);

        final fried = draft.copyWith(selectedMethod: CookingMethod.goreng);
        // 200 * 1.20 = 240
        expect(fried.scaledCalories, 240);
      },
    );
  });
}
