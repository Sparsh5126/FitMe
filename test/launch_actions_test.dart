import 'package:flutter_test/flutter_test.dart';

import 'package:fitme/core/launch/home_widget_sync.dart';
import 'package:fitme/core/launch/launch_actions.dart';
import 'package:fitme/core/models/user_profile.dart';
import 'package:fitme/features/nutrition/models/food_item.dart';

FoodItem _f(int kcal, int protein) => FoodItem(
  id: 'f$kcal',
  name: 'Food',
  calories: kcal,
  protein: protein,
  carbs: 0,
  fats: 0,
);

void main() {
  group('LaunchAction.parse', () {
    test('reads shortcut types and widget URIs', () {
      expect(LaunchAction.parse('scan'), LaunchAction.scan);
      expect(LaunchAction.parse('fitme://chat'), LaunchAction.chat);
      expect(LaunchAction.parse('fitme://home'), LaunchAction.home);
      expect(LaunchAction.parse('workout'), LaunchAction.workout);
    });

    test('ignores empty, unknown and the plugin\'s "true" placeholder', () {
      expect(LaunchAction.parse(null), isNull);
      expect(LaunchAction.parse(''), isNull);
      expect(LaunchAction.parse('true'), isNull);
      expect(LaunchAction.parse('fitme://nope'), isNull);
    });
  });

  group('WidgetSnapshot', () {
    final profile = UserProfile.fromMap({
      'dailyCalories': 2180,
      'dailyProtein': 150,
    });
    final now = DateTime(2026, 12, 3, 9);

    test('shows calories left, progress and protein', () {
      final s = WidgetSnapshot.from([_f(1000, 60), _f(540, 52)], profile, now);
      expect(s.kcalLeft, '640');
      expect(s.kcalLine, '1,540 / 2,180 kcal');
      expect(s.proteinLine, 'Protein 112 / 150 g');
      expect(s.progress, 71);
      expect(s.date, '2026-12-03');
    });

    test('over target shows how far over and caps the bar', () {
      final s = WidgetSnapshot.from([_f(2400, 100)], profile, now);
      expect(s.kcalLeft, '+220');
      expect(s.progress, 100);
    });

    test('an empty day starts at the full target', () {
      final s = WidgetSnapshot.from(const [], profile, now);
      expect(s.kcalLeft, '2,180');
      expect(s.progress, 0);
    });
  });
}
