import 'package:flutter_test/flutter_test.dart';
import 'package:fitme/features/nutrition/models/custom_meal_ingredient.dart';

void main() {
  group('CustomMealIngredient', () {
    test('exposes quantity as the current amount for UI display', () {
      final ingredient = CustomMealIngredient(
        foodId: '1',
        name: 'Oats',
        amount: 2.5,
        unit: 'serving',
        calories: 100,
        protein: 5,
        carbs: 10,
        fats: 3,
        baseAmount: 1.0,
        baseCal: 100,
        basePro: 5,
        baseCarb: 10,
        baseFat: 3,
      );

      expect(ingredient.quantity, 2.5);
    });
  });
}
