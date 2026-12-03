import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:fitme/core/storage/local_store.dart';
import 'package:fitme/features/nutrition/models/food_item.dart';
import 'package:fitme/features/nutrition/providers/nutrition_provider.dart';
import 'package:fitme/features/nutrition/repositories/nutrition_repository.dart';

FoodItem _food(String id, {String? date}) => FoodItem(
  id: id,
  name: 'Oats',
  calories: 150,
  protein: 5,
  carbs: 27,
  fats: 3,
  dateString: date, // null → FoodItem defaults to today
);

void main() {
  late ProviderContainer container;
  final repo = NutritionRepository();
  final now = DateTime.now();
  final threeDaysAgo = DateTime(now.year, now.month, now.day - 3);

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await LocalStore.clearAll();
    container = ProviderContainer();
  });

  tearDown(() => container.dispose());

  test('a new log goes to the selected past day, not today', () async {
    container.read(selectedDateProvider.notifier).setDate(threeDaysAgo);
    // Items from search/chat arrive stamped with today's date.
    await container.read(foodActionsProvider).logFood(_food('a'));

    final onPastDay = await repo.getLogsForDate(FoodItem.dateFor(threeDaysAgo));
    final onToday = await repo.getLogsForDate(FoodItem.dateFor(now));
    expect(onPastDay.map((f) => f.id), ['a']);
    expect(onToday, isEmpty);

    // The timestamp falls on that day too, so day-based stats agree.
    final ts = DateTime.fromMillisecondsSinceEpoch(onPastDay.single.timestamp);
    expect(FoodItem.dateFor(ts), FoodItem.dateFor(threeDaysAgo));
  });

  test('with today selected, logging still goes to today', () async {
    await container.read(foodActionsProvider).logFood(_food('b'));
    final onToday = await repo.getLogsForDate(FoodItem.dateFor(now));
    expect(onToday.map((f) => f.id), ['b']);
  });

  test('copy previous day copies onto the selected day', () async {
    final dayBefore = DateTime(now.year, now.month, now.day - 4);
    await repo.addLogOnly(_food('old', date: FoodItem.dateFor(dayBefore)));
    container.read(selectedDateProvider.notifier).setDate(threeDaysAgo);

    await container.read(foodActionsProvider).copyYesterdayMeals();

    final copied = await repo.getLogsForDate(FoodItem.dateFor(threeDaysAgo));
    expect(copied, hasLength(1));
    expect(copied.single.name, 'Oats');
  });
}
