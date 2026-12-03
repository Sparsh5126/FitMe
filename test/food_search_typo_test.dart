import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:fitme/features/nutrition/models/food_item.dart';
import 'package:fitme/features/nutrition/services/food_knowledge_resolver.dart';

List<FoodItem> _load(String path) => (jsonDecode(File(path).readAsStringSync())
        as List)
    .map((m) => FoodItem(
          id: m['id'],
          name: m['name'],
          calories: m['calories'],
          protein: m['protein'],
          carbs: m['carbs'],
          fats: m['fats'],
          consumedAmount: (m['consumedAmount'] as num).toDouble(),
          consumedUnit: m['consumedUnit'],
        ))
    .toList();

/// Keeps the test offline: online sources (Open Food Facts, USDA) fail fast
/// and the resolver falls back to the bundled foods only.
class _NoNetwork extends HttpOverrides {
  @override
  HttpClient createHttpClient(SecurityContext? context) =>
      throw const SocketException('network disabled in tests');
}

void main() {
  late List<FoodItem> foods;

  setUpAll(() {
    HttpOverrides.global = _NoNetwork();
    foods = [
      ..._load('assets/common_foods.json'),
      ..._load('assets/gym_foods.json'),
      ..._load('assets/indian_foods.json'),
    ];
  });

  setUp(() => SharedPreferences.setMockInitialValues({}));

  Future<List<String>> top(String q, [int n = 5]) async {
    final r = await FoodKnowledgeResolver.search(
      query: q,
      customs: const [],
      commonFoods: foods,
      recents: const [],
      favorites: const [],
    );
    return r.take(n).map((f) => f.name.toLowerCase()).toList();
  }

  // Each misspelling should surface a food containing the expected word.
  const cases = {
    'panner': 'paneer',
    'palak panner': 'palak paneer',
    'biriyani': 'biryani',
    'chhole': 'chole',
    'rajmah': 'raj',
    'kichdi': 'khi',
    'parotta': 'parantha',
    'dal makhni': 'dal makhani',
    'rasgula': 'rasgulla',
    'chiken brest': 'chicken breast',
    'boild egg': 'boiled egg',
    'idly': 'idli',
    'upama': 'upma',
  };

  for (final e in cases.entries) {
    test('"${e.key}" finds ${e.value}', () async {
      final hits = await top(e.key);
      expect(
        hits.any((n) => n.contains(e.value)),
        isTrue,
        reason: 'top results for "${e.key}": $hits',
      );
    });
  }

  test('exact spelling still ranks first', () async {
    final hits = await top('palak paneer', 1);
    expect(hits.single, contains('palak paneer'));
  });

  test('a short unrelated word does not fuzzy-match everything', () async {
    // "tea" must not pull in "dal" etc. via loose edits.
    final hits = await top('tea', 10);
    expect(hits.where((n) => n.contains('dal')), isEmpty, reason: '$hits');
  });
}
