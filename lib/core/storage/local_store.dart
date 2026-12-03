import 'dart:async';
import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

/// On-device storage that replaces Firestore. FitMe keeps all data locally.
///
/// Two shapes are supported:
/// * **Collections**: maps of `id → JSON object` (logs, favorites, workouts…).
/// * **Documents**: a single JSON object (the user profile).
///
/// Everything is stored as JSON strings in SharedPreferences and cached in
/// memory after the first read, so repeated reads don't re-decode. `watch*`
/// streams emit the current value right away and again after every write, which
/// lets providers react the way Firestore snapshots used to.
///
/// Trade-off: every write re-serialises the whole collection. That's fine for
/// a few thousand food logs. If the logs grow past that, move to sqlite/drift.
class LocalStore {
  LocalStore._();

  static const _prefix = 'store_v1:';

  static final Map<String, Map<String, Map<String, dynamic>>> _collections = {};
  static final Map<String, Map<String, dynamic>?> _docs = {};
  static final Map<String, StreamController<void>> _changes = {};

  static StreamController<void> _controller(String key) =>
      _changes.putIfAbsent(key, () => StreamController<void>.broadcast());

  static void _notify(String key) => _controller(key).add(null);

  // ── Collections ───────────────────────────────────────────────────────────

  static Future<Map<String, Map<String, dynamic>>> _load(String col) async {
    final cached = _collections[col];
    if (cached != null) return cached;
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString('$_prefix$col');
    final map = <String, Map<String, dynamic>>{};
    if (raw != null) {
      final decoded = jsonDecode(raw) as Map<String, dynamic>;
      decoded.forEach((k, v) => map[k] = Map<String, dynamic>.from(v as Map));
    }
    _collections[col] = map;
    return map;
  }

  static Future<void> _persist(String col) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('$_prefix$col', jsonEncode(_collections[col]));
    _notify(col);
  }

  /// All objects in [col], copied so callers can't mutate the cache.
  static Future<List<Map<String, dynamic>>> all(String col) async {
    final map = await _load(col);
    return map.values.map((e) => Map<String, dynamic>.from(e)).toList();
  }

  static Future<Map<String, dynamic>?> get(String col, String id) async {
    final map = await _load(col);
    final v = map[id];
    return v == null ? null : Map<String, dynamic>.from(v);
  }

  /// Insert or replace one object.
  static Future<void> put(
    String col,
    String id,
    Map<String, dynamic> data,
  ) async {
    final map = await _load(col);
    map[id] = Map<String, dynamic>.from(data);
    await _persist(col);
  }

  /// Insert or replace many objects with a single write.
  static Future<void> putAll(
    String col,
    Map<String, Map<String, dynamic>> entries,
  ) async {
    if (entries.isEmpty) return;
    final map = await _load(col);
    entries.forEach((id, data) => map[id] = Map<String, dynamic>.from(data));
    await _persist(col);
  }

  /// Merge fields into an existing object (or create it).
  static Future<void> merge(
    String col,
    String id,
    Map<String, dynamic> fields,
  ) async {
    final map = await _load(col);
    map[id] = {...?map[id], ...fields};
    await _persist(col);
  }

  static Future<void> delete(String col, String id) async {
    final map = await _load(col);
    if (map.remove(id) != null) await _persist(col);
  }

  /// Delete every object for which [test] returns true. Returns how many.
  static Future<int> deleteWhere(
    String col,
    bool Function(Map<String, dynamic>) test,
  ) async {
    final map = await _load(col);
    final ids = map.entries.where((e) => test(e.value)).map((e) => e.key);
    final toRemove = ids.toList();
    for (final id in toRemove) {
      map.remove(id);
    }
    if (toRemove.isNotEmpty) await _persist(col);
    return toRemove.length;
  }

  /// Emits all objects now and after every change to [col].
  static Stream<List<Map<String, dynamic>>> watch(String col) =>
      _watch(col, () => all(col));

  // ── Single documents ──────────────────────────────────────────────────────

  static String _docKey(String name) => 'doc:$name';

  static Future<Map<String, dynamic>?> getDoc(String name) async {
    final key = _docKey(name);
    if (_docs.containsKey(key)) {
      final v = _docs[key];
      return v == null ? null : Map<String, dynamic>.from(v);
    }
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString('$_prefix$key');
    final value =
        raw == null ? null : Map<String, dynamic>.from(jsonDecode(raw) as Map);
    _docs[key] = value;
    return value == null ? null : Map<String, dynamic>.from(value);
  }

  static Future<void> setDoc(String name, Map<String, dynamic> data) async {
    final key = _docKey(name);
    _docs[key] = Map<String, dynamic>.from(data);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('$_prefix$key', jsonEncode(data));
    _notify(key);
  }

  /// Merge fields into a document (creating it if missing).
  static Future<void> mergeDoc(String name, Map<String, dynamic> fields) async {
    final current = await getDoc(name) ?? <String, dynamic>{};
    await setDoc(name, {...current, ...fields});
  }

  static Stream<Map<String, dynamic>?> watchDoc(String name) =>
      _watch(_docKey(name), () => getDoc(name));

  /// Re-reads [read] whenever [key] changes. Uses an explicit controller
  /// (not async*) so cancelling a listener never waits on a pending read.
  static Stream<T> _watch<T>(String key, Future<T> Function() read) {
    StreamSubscription<void>? changes;
    late final StreamController<T> out;
    Future<void> emit() async {
      final value = await read();
      if (!out.isClosed) out.add(value);
    }

    out = StreamController<T>(
      onListen: () {
        changes = _controller(key).stream.listen((_) => emit());
        emit();
      },
      onCancel: () async {
        await changes?.cancel();
        await out.close();
      },
    );
    return out.stream;
  }

  // ── Maintenance ───────────────────────────────────────────────────────────

  /// Wipes every collection and document written through this store.
  static Future<void> clearAll() async {
    final prefs = await SharedPreferences.getInstance();
    for (final k in prefs.getKeys().where((k) => k.startsWith(_prefix))) {
      await prefs.remove(k);
    }
    _collections.clear();
    _docs.clear();
    for (final key in _changes.keys) {
      _notify(key);
    }
  }
}

/// Collection and document names, kept in one place.
abstract final class StoreKeys {
  static const profile = 'profile';
  static const logs = 'logs';
  static const recents = 'recents';
  static const favorites = 'favorites';
  static const customMeals = 'custom_meals';
  static const workouts = 'workouts';
  static const exercises = 'exercises';
  static const userFoods = 'user_foods';
  static const workoutPlans = 'workout_plans';
}
