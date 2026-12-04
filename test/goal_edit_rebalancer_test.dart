import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:fitme/core/models/user_profile.dart';
import 'package:fitme/core/storage/local_store.dart';
import 'package:fitme/features/dashboard/providers/user_provider.dart';
import 'package:fitme/features/nutrition/models/food_item.dart';
import 'package:fitme/features/nutrition/repositories/nutrition_repository.dart';
import 'package:fitme/features/rebalancer/services/rebalancer_service.dart';

UserProfile _profile() => UserProfile.fromOnboarding(
  uid: 'local',
  name: 'Test',
  age: 25,
  weight: 70,
  height: 175,
  gender: 'male',
  goalWeight: 70,
  activityLevel: 'moderate',
  dietType: 'nonveg',
  appUse: 'both',
  mantra: '',
);

void main() {
  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await LocalStore.clearAll();
  });

  test('withGoals updates base and adjusted goals', () {
    final p = _profile().withGoals(
      calories: 2700,
      protein: 180,
      carbs: 300,
      fats: 80,
    );
    expect(p.dailyCalories, 2700);
    expect(p.dynamicCalories, 2700);
    expect(p.dailyProtein, 180);
    expect(p.dynamicFats, 80);
  });

  test('Monday reset keeps goals the user edited', () async {
    await ProfileRepository.save(
      _profile().withGoals(calories: 2700, protein: 180, carbs: 300, fats: 80),
    );

    // 2026-12-07 is a Monday.
    await RebalancerService.runIfDue(now: DateTime(2026, 12, 7, 9));

    final after = (await ProfileRepository.get())!;
    expect(after.dynamicCalories, 2700);
    expect(after.dynamicProtein, 180);
    expect(after.dailyCalories, 2700);
  });

  test('midweek re-balance works from the edited goals, not the old ones', () async {
    final original = _profile();
    await ProfileRepository.save(
      original.withGoals(calories: 2700, protein: 180, carbs: 300, fats: 80),
    );

    // Wednesday with nothing logged Mon–Tue: goals go up, capped at +20%
    // of the edited base (2700 → 3240), never back to the old base.
    await RebalancerService.runIfDue(now: DateTime(2026, 12, 9, 9));

    final after = (await ProfileRepository.get())!;
    expect(after.dailyCalories, 2700);
    expect(after.dynamicCalories, greaterThanOrEqualTo(2700));
    expect(after.dynamicCalories, lessThanOrEqualTo((2700 * 1.2).round()));
  });

  group('days without logs', () {
    final repo = NutritionRepository();
    // Week of Mon 2026-12-07; "today" is Thu 2026-12-10 (3 days remaining).
    final thursday = DateTime(2026, 12, 10, 9);

    Future<UserProfile> base() async {
      final p = _profile().withGoals(
        calories: 2000,
        protein: 150,
        carbs: 200,
        fats: 70,
      );
      await ProfileRepository.save(p);
      return p;
    }

    FoodItem meal(String date, int kcal) => FoodItem(
      id: '$date-$kcal',
      name: 'Meal',
      calories: kcal,
      protein: 0,
      carbs: 0,
      fats: 0,
      dateString: date,
    );

    test('a brand-new user with no logs keeps the base goals', () async {
      await base();
      await RebalancerService.runIfDue(now: thursday);
      final after = (await ProfileRepository.get())!;
      expect(after.dynamicCalories, 2000);
      expect(after.dynamicProtein, 150);
    });

    test('unlogged days are ignored, logged days are balanced', () async {
      await base();
      // Logged Monday only, 400 under target. Tue/Wed have no logs.
      await repo.addLog(meal('2026-12-07', 1600));
      await RebalancerService.runIfDue(now: thursday);
      final after = (await ProfileRepository.get())!;
      // 400 kcal spread over the 3 remaining days ≈ +133, not +2000-ish.
      expect(after.dynamicCalories, 2133);
    });

    test('over-eating on a logged day lowers the goal', () async {
      await base();
      await repo.addLog(meal('2026-12-08', 2600));
      await RebalancerService.runIfDue(now: thursday);
      final after = (await ProfileRepository.get())!;
      expect(after.dynamicCalories, 1800); // -600 / 3
    });

    test('a partly logged day does not raise the goal', () async {
      await base();
      // Only a 300 kcal breakfast logged on Tuesday: an unfinished log.
      await repo.addLog(meal('2026-12-08', 300));
      await RebalancerService.runIfDue(now: thursday);
      final after = (await ProfileRepository.get())!;
      expect(after.dynamicCalories, 2000);
    });

    test('a partly logged day is skipped, full days still balance', () async {
      await base();
      await repo.addLog(meal('2026-12-07', 2600)); // 600 over
      await repo.addLog(meal('2026-12-08', 300)); // unfinished: skipped
      await RebalancerService.runIfDue(now: thursday);
      final after = (await ProfileRepository.get())!;
      expect(after.dynamicCalories, 1800); // -600 / 3
    });

    test('a day with exactly 500 kcal does not count', () async {
      await base();
      await repo.addLog(meal('2026-12-08', 500));
      await RebalancerService.runIfDue(now: thursday);
      final after = (await ProfileRepository.get())!;
      expect(after.dynamicCalories, 2000);
    });

    test('a day just over 500 kcal counts', () async {
      await base();
      await repo.addLog(meal('2026-12-08', 501)); // 1499 under
      await RebalancerService.runIfDue(now: thursday);
      final after = (await ProfileRepository.get())!;
      expect(after.dynamicCalories, 2400); // +500 capped at +20%
    });

    test('water-only days do not count as logged', () async {
      await base();
      await repo.addLog(meal('2026-12-08', 0));
      await RebalancerService.runIfDue(now: thursday);
      final after = (await ProfileRepository.get())!;
      expect(after.dynamicCalories, 2000);
    });
  });
}
