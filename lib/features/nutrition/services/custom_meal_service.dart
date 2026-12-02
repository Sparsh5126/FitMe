import 'package:uuid/uuid.dart';
import 'package:fitme/core/storage/local_store.dart';
import 'package:fitme/features/nutrition/models/food_item.dart';
import 'package:fitme/features/nutrition/models/custom_meal_ingredient.dart';

/// CRUD for user-created custom meals, stored on-device in the same
/// collection that NutritionRepository.watchCustomMeals() reads, with an extra
/// [ingredientItems] list so the form can reload ingredients in edit mode.
class CustomMealService {
  static const _col = StoreKeys.customMeals;

  static List<FoodItem> _sorted(List<Map<String, dynamic>> rows) =>
      rows.map((m) => FoodItem.fromMap(m, m['id'] as String?)).toList()
        ..sort((a, b) => b.timestamp.compareTo(a.timestamp));

  // ── Read ──────────────────────────────────────────────────────────────────

  /// Stream of all custom meals, newest first.
  static Stream<List<FoodItem>> stream() =>
      LocalStore.watch(_col).map(_sorted);

  /// One-shot fetch of all custom meals.
  static Future<List<FoodItem>> fetchAll() async =>
      _sorted(await LocalStore.all(_col));

  /// The full ingredient list for a custom meal.
  static Future<List<CustomMealIngredient>> fetchIngredients(String id) async {
    final rows = await LocalStore.all(_col);
    final data = rows.where((m) => m['id'] == id).firstOrNull;
    if (data == null) return [];
    final raw = data['ingredientItems'] as List<dynamic>? ?? [];
    return raw
        .map(
          (e) =>
              CustomMealIngredient.fromMap(Map<String, dynamic>.from(e as Map)),
        )
        .toList();
  }

  // ── Write ─────────────────────────────────────────────────────────────────

  /// Create a new custom meal. Returns its id.
  static Future<String> create(CustomMealDraft draft) async {
    final id = const Uuid().v4();
    await LocalStore.put(_col, id, _toMap(id, draft));
    return id;
  }

  /// Update an existing custom meal.
  static Future<void> update(String id, CustomMealDraft draft) async {
    await LocalStore.deleteWhere(_col, (m) => m['id'] == id);
    await LocalStore.put(_col, id, _toMap(id, draft));
  }

  /// Delete a custom meal.
  static Future<void> delete(String id) =>
      LocalStore.deleteWhere(_col, (m) => m['id'] == id);

  // ── Serialisation ─────────────────────────────────────────────────────────

  /// Builds the stored map. Stores FoodItem-compatible fields AND the full
  /// ingredient list so the form can reload them in edit mode.
  static Map<String, dynamic> _toMap(String id, CustomMealDraft draft) {
    final totalCal = draft.ingredients.fold<int>(0, (s, i) => s + i.calories);
    final totalPro = draft.ingredients.fold<int>(0, (s, i) => s + i.protein);
    final totalCarb = draft.ingredients.fold<int>(0, (s, i) => s + i.carbs);
    final totalFat = draft.ingredients.fold<int>(0, (s, i) => s + i.fats);

    final servings = draft.servings > 0 ? draft.servings : 1;
    final calPerServing = (totalCal / servings).round();
    final proPerServing = (totalPro / servings).round();
    final carbPerServing = (totalCarb / servings).round();
    final fatPerServing = (totalFat / servings).round();

    return {
      // FoodItem-compatible fields (used by NutritionRepository.watchCustomMeals)
      'id': id,
      'name': draft.name,
      'calories': calPerServing,
      'protein': proPerServing,
      'carbs': carbPerServing,
      'fats': fatPerServing,
      'consumedAmount': 1.0,
      'consumedUnit': 'serving',
      'isAiLogged': false,
      'isFavorite': false,
      'dateString': FoodItem.dateFor(DateTime.now()),
      'timestamp': DateTime.now().millisecondsSinceEpoch,
      // Extended fields
      'servings': servings,
      'notes': draft.notes,
      'ingredientItems': draft.ingredients.map((i) => i.toMap()).toList(),
    };
  }

}

// ── Draft DTO ─────────────────────────────────────────────────────────────────

class CustomMealDraft {
  final String name;
  final int servings;
  final List<CustomMealIngredient> ingredients;
  final String notes;

  const CustomMealDraft({
    required this.name,
    this.servings = 1,
    required this.ingredients,
    this.notes = '',
  });
}
