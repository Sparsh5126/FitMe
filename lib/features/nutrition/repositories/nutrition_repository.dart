import 'package:fitme/core/storage/local_store.dart';
import 'package:fitme/features/nutrition/models/food_item.dart';

/// Food logs, recents, favorites and custom meals, all stored on-device.
class NutritionRepository {
  static const _maxRecents = 30;

  /// Strictly increasing timestamp so foods logged in the same millisecond
  /// (e.g. "Log All") still sort newest-first.
  static int _lastStamp = 0;
  static int _nextStamp() {
    final now = DateTime.now().millisecondsSinceEpoch;
    _lastStamp = now > _lastStamp ? now : _lastStamp + 1;
    return _lastStamp;
  }

  static String _nameKey(String name) =>
      name.toLowerCase().trim().replaceAll(' ', '_');

  static List<FoodItem> _foods(List<Map<String, dynamic>> rows) =>
      rows.map((m) => FoodItem.fromMap(m)).toList();

  static int _byTimestamp(FoodItem a, FoodItem b) =>
      a.timestamp.compareTo(b.timestamp);

  // ─────────────────────────────────────────
  // DAILY LOGS
  // ─────────────────────────────────────────
  Stream<List<FoodItem>> watchLogsForDate(String dateString) {
    return LocalStore.watch(StoreKeys.logs).map(
      (rows) =>
          _foods(rows).where((l) => l.dateString == dateString).toList()
            ..sort(_byTimestamp),
    );
  }

  Future<List<FoodItem>> getLogsForDate(String dateString) async {
    final logs = _foods(await LocalStore.all(StoreKeys.logs));
    return logs.where((l) => l.dateString == dateString).toList()
      ..sort(_byTimestamp);
  }

  Future<void> addLog(FoodItem food) async {
    await LocalStore.put(StoreKeys.logs, food.id, food.toMap());
    await _saveToRecents(food);
  }

  /// Like [addLog] but skips the recents side-effect.
  /// Used for recipe-sourced logs, which live in Customs instead of Recents.
  Future<void> addLogOnly(FoodItem food) =>
      LocalStore.put(StoreKeys.logs, food.id, food.toMap());

  Future<void> updateLog(FoodItem food) =>
      LocalStore.put(StoreKeys.logs, food.id, food.toMap());

  Future<void> deleteLog(String id) => LocalStore.delete(StoreKeys.logs, id);

  /// Copies the meals of the day before [day] onto [day] (default today).
  Future<void> copyYesterdayLogs([DateTime? day]) async {
    final now = DateTime.now();
    final target = day ?? now;
    final yesterdayStr = FoodItem.dateFor(
      DateTime(target.year, target.month, target.day - 1),
    );
    final todayStr = FoodItem.dateFor(target);
    final ts = DateTime(
      target.year,
      target.month,
      target.day,
      now.hour,
      now.minute,
      now.second,
    ).millisecondsSinceEpoch;

    final yesterday = await getLogsForDate(yesterdayStr);
    final copies = <String, Map<String, dynamic>>{};
    for (final food in yesterday) {
      final copy = food.copyWith(
        id: '${food.id}_copy_$ts',
        dateString: todayStr,
        timestamp: ts,
      );
      copies[copy.id] = copy.toMap();
    }
    await LocalStore.putAll(StoreKeys.logs, copies);
  }

  /// Logs from [monday] through the following Sunday (used by the re-balancer).
  Future<List<FoodItem>> getLogsForWeek(DateTime monday) =>
      getLogsForRange(monday, monday.add(const Duration(days: 6)));

  /// Logs whose date falls between [start] and [end], inclusive.
  Future<List<FoodItem>> getLogsForRange(DateTime start, DateTime end) async {
    final startStr = FoodItem.dateFor(start);
    final endStr = FoodItem.dateFor(end);
    final logs = _foods(await LocalStore.all(StoreKeys.logs));
    // dateString is yyyy-MM-dd, so string comparison is date comparison.
    return logs
        .where(
          (l) =>
              l.dateString.compareTo(startStr) >= 0 &&
              l.dateString.compareTo(endStr) <= 0,
        )
        .toList();
  }

  // ─────────────────────────────────────────
  // RECENTS (last 30, auto-managed)
  // ─────────────────────────────────────────
  Future<List<FoodItem>> getRecents() async {
    final recents = _foods(await LocalStore.all(StoreKeys.recents))
      ..sort((a, b) => b.timestamp.compareTo(a.timestamp));
    return recents.take(_maxRecents).toList();
  }

  Future<void> _saveToRecents(FoodItem food) async {
    final stamped = food.copyWith(timestamp: _nextStamp());
    await LocalStore.put(StoreKeys.recents, _nameKey(food.name), stamped.toMap());

    final all = _foods(await LocalStore.all(StoreKeys.recents))
      ..sort((a, b) => b.timestamp.compareTo(a.timestamp));
    if (all.length > _maxRecents) {
      final keep = all.take(_maxRecents).map((f) => _nameKey(f.name)).toSet();
      await LocalStore.deleteWhere(
        StoreKeys.recents,
        (m) => !keep.contains(_nameKey(m['name'] as String? ?? '')),
      );
    }
  }

  // ─────────────────────────────────────────
  // FAVORITES
  // ─────────────────────────────────────────
  Stream<List<FoodItem>> watchFavorites() {
    return LocalStore.watch(StoreKeys.favorites).map(
      (rows) =>
          _foods(rows)..sort((a, b) => b.timestamp.compareTo(a.timestamp)),
    );
  }

  Future<void> addFavorite(FoodItem food) => LocalStore.put(
    StoreKeys.favorites,
    _nameKey(food.name),
    food.copyWith(isFavorite: true).toMap(),
  );

  Future<void> removeFavorite(String foodName) =>
      LocalStore.delete(StoreKeys.favorites, _nameKey(foodName));

  // ─────────────────────────────────────────
  // CUSTOM MEALS
  // ─────────────────────────────────────────
  Stream<List<FoodItem>> watchCustomMeals() {
    return LocalStore.watch(StoreKeys.customMeals).map(
      (rows) =>
          _foods(rows)..sort((a, b) => b.timestamp.compareTo(a.timestamp)),
    );
  }

  Future<void> saveCustomMeal(FoodItem food) =>
      LocalStore.put(StoreKeys.customMeals, _nameKey(food.name), food.toMap());

  Future<void> deleteCustomMeal(String foodName) async {
    final key = _nameKey(foodName);
    // Custom meals made in the form are keyed by id, recipes by name.
    await LocalStore.deleteWhere(
      StoreKeys.customMeals,
      (m) => _nameKey(m['name'] as String? ?? '') == key,
    );
  }
}
