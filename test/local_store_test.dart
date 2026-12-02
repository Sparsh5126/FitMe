import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:fitme/core/storage/local_store.dart';
import 'package:fitme/features/nutrition/models/food_item.dart';
import 'package:fitme/features/nutrition/repositories/nutrition_repository.dart';

FoodItem _food(String id, String name, String date, {int cal = 100}) =>
    FoodItem(
      id: id,
      name: name,
      calories: cal,
      protein: 10,
      carbs: 10,
      fats: 5,
      dateString: date,
    );

void main() {
  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await LocalStore.clearAll();
  });

  group('LocalStore', () {
    test('put/get/delete round-trip survives a cold cache', () async {
      await LocalStore.put('c', 'a', {'x': 1});
      expect((await LocalStore.get('c', 'a'))?['x'], 1);

      // Values are persisted, not just cached.
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getString('store_v1:c'), contains('"x":1'));

      await LocalStore.delete('c', 'a');
      expect(await LocalStore.get('c', 'a'), isNull);
    });

    test('watch emits current value and again after writes', () async {
      final emissions = <int>[];
      final sub = LocalStore.watch('w').listen((rows) => emissions.add(rows.length));
      await Future<void>.delayed(Duration.zero);
      await LocalStore.put('w', '1', {'v': 1});
      await LocalStore.put('w', '2', {'v': 2});
      await Future<void>.delayed(Duration.zero);
      await sub.cancel();
      expect(emissions.first, 0);
      expect(emissions.last, 2);
    });

    test('mergeDoc keeps existing fields', () async {
      await LocalStore.setDoc('profile', {'name': 'A', 'currentStreak': 1});
      await LocalStore.mergeDoc('profile', {'currentStreak': 5});
      final doc = await LocalStore.getDoc('profile');
      expect(doc, {'name': 'A', 'currentStreak': 5});
    });
  });

  group('NutritionRepository', () {
    final repo = NutritionRepository();

    test('logs are filtered by date and range', () async {
      await repo.addLog(_food('1', 'Rice', '2026-12-01'));
      await repo.addLog(_food('2', 'Dal', '2026-12-02'));
      await repo.addLog(_food('3', 'Egg', '2026-12-05'));

      expect((await repo.getLogsForDate('2026-12-02')).map((f) => f.id), ['2']);
      final range = await repo.getLogsForRange(
        DateTime(2026, 12, 1),
        DateTime(2026, 12, 2),
      );
      expect(range.map((f) => f.id).toSet(), {'1', '2'});
    });

    test('updateLog replaces instead of duplicating', () async {
      await repo.addLog(_food('1', 'Rice', '2026-12-01', cal: 100));
      await repo.updateLog(_food('1', 'Rice', '2026-12-01', cal: 250));
      final logs = await repo.getLogsForDate('2026-12-01');
      expect(logs, hasLength(1));
      expect(logs.single.calories, 250);
    });

    test('recents dedupe by name and cap at 30', () async {
      for (var i = 0; i < 35; i++) {
        await repo.addLog(_food('id$i', 'Food $i', '2026-12-01'));
      }
      await repo.addLog(_food('again', 'food 0', '2026-12-01'));
      final recents = await repo.getRecents();
      expect(recents, hasLength(30));
      expect(recents.first.name.toLowerCase(), 'food 0');
    });

    test('copyYesterdayLogs copies to today with new ids', () async {
      final now = DateTime.now();
      final yesterday = FoodItem.dateFor(now.subtract(const Duration(days: 1)));
      await repo.addLog(_food('y1', 'Oats', yesterday));
      await repo.copyYesterdayLogs();
      final today = await repo.getLogsForDate(FoodItem.dateFor(now));
      expect(today, hasLength(1));
      expect(today.single.id, isNot('y1'));
      expect(today.single.name, 'Oats');
    });

    test('favorites toggle by name', () async {
      await repo.addFavorite(_food('1', 'Paneer', '2026-12-01'));
      expect(await repo.watchFavorites().first, hasLength(1));
      await repo.removeFavorite('paneer');
      expect(await repo.watchFavorites().first, isEmpty);
    });
  });
}
