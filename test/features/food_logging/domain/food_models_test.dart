import 'package:flutter_test/flutter_test.dart';
import 'package:yukdiet/features/food_logging/domain/food_models.dart';

void main() {
  group('FoodItemDraft scaling', () {
    test('scales calories and macros cleanly with portion and preserves method label', () {
      final draft = FoodItemDraft.fromJson({
        'name': 'Kopi Susu',
        'portionDesc': '1 gelas (200ml)',
        'cookingMethod': 'Minuman',
        'calories': 120,
        'carbsG': 18.0,
        'proteinG': 2.0,
        'fatG': 5.0,
      });

      expect(draft.scaledCalories, 120);
      expect(draft.cookingMethod, 'Minuman');

      final halfMore = draft.copyWith(portionMultiplier: 1.5);
      expect(halfMore.scaledCalories, 180);
      expect(halfMore.scaledCarbsG, 27.0);
      expect(halfMore.toSavedJson()['cookingMethod'], 'Minuman');
      expect(halfMore.toSavedJson()['portionDesc'], '1 gelas (200ml) (1.5x)');

      final missingMethod = FoodItemDraft.fromJson({
        'name': 'Tempe Goreng',
        'portionDesc': '1 potong',
        'calories': 90,
        'carbsG': 4.0,
        'proteinG': 5.0,
        'fatG': 6.0,
      });
      expect(missingMethod.cookingMethod, 'Sesuai input');
    });
  });
}
