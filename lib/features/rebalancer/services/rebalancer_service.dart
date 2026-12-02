import 'package:fitme/core/models/user_profile.dart';
import 'package:fitme/features/dashboard/providers/user_provider.dart';
import 'package:fitme/features/nutrition/repositories/nutrition_repository.dart';

class RebalancerService {
  static final _repo = NutritionRepository();

  // ─────────────────────────────────────────
  // CALL THIS ON APP OPEN
  // Checks if rebalance is due and runs it
  // ─────────────────────────────────────────
  /// [now] is injectable for tests; defaults to the current time.
  static Future<void> runIfDue({DateTime? now}) async {
    final at = now ?? DateTime.now();
    final data = await ProfileRepository.raw();
    if (data.isEmpty) return;

    final profile = UserProfile.fromMap(data);
    final today = _dateStr(at);
    final lastRun = data['rebalancerLastRun'] as String? ?? '';

    // Already ran today — skip
    if (lastRun == today) return;

    // Monday reset: restore dynamic goals to base goals
    if (at.weekday == DateTime.monday) {
      await _resetToBase(profile, today);
      return;
    }

    // Any other day: calculate adjusted goals
    await _rebalance(profile, today, at);
  }

  // ─────────────────────────────────────────
  // MONDAY RESET
  // ─────────────────────────────────────────
  static Future<void> _resetToBase(UserProfile profile, String today) async {
    await ProfileRepository.update({
      'dynamicCalories': profile.dailyCalories,
      'dynamicProtein': profile.dailyProtein,
      'dynamicCarbs': profile.dailyCarbs,
      'dynamicFats': profile.dailyFats,
      'rebalancerLastRun': today,
    });
  }

  // ─────────────────────────────────────────
  // REBALANCE LOGIC
  // ─────────────────────────────────────────
  static Future<void> _rebalance(
    UserProfile profile,
    String today,
    DateTime now,
  ) async {

    // Find start of current week (Monday)
    final monday = now.subtract(Duration(days: now.weekday - 1));

    // Fetch all logs from Monday to yesterday
    final logs = await _repo.getLogsForWeek(monday);

    // Days elapsed this week (not counting today)
    final daysElapsed = now.weekday - 1; // Mon=1, so today - 1
    final daysRemaining = 7 - now.weekday; // days left after today

    if (daysElapsed == 0 || daysRemaining == 0) {
      await ProfileRepository.update({
        'rebalancerLastRun': today,
      });
      return;
    }

    // Actual consumed Mon–yesterday, only on days with food logged.
    // A day with nothing logged (including days before the user started) is
    // unknown, not 0 kcal, so it's left out of both target and actual.
    // Otherwise a new user, or one who skipped logging, gets a large
    // "catch-up" surplus they never earned.
    final todayStr = _dateStr(now);
    final loggedDays = <String>{};
    double actualCalories = 0,
        actualProtein = 0,
        actualCarbs = 0,
        actualFats = 0;
    for (final log in logs) {
      if (log.dateString.compareTo(todayStr) >= 0) continue;
      if (log.calories > 0) loggedDays.add(log.dateString);
      actualCalories += log.calories;
      actualProtein += log.protein;
      actualCarbs += log.carbs;
      actualFats += log.fats;
    }

    if (loggedDays.isEmpty) {
      // Nothing to balance against: use the base goals.
      await _resetToBase(profile, today);
      return;
    }

    final countedDays = loggedDays.length;
    final targetCalories = profile.dailyCalories * countedDays;
    final targetProtein = profile.dailyProtein * countedDays;
    final targetCarbs = profile.dailyCarbs * countedDays;
    final targetFats = profile.dailyFats * countedDays;

    // Debt/credit: positive = under-consumed (need more), negative = over-consumed
    final debtCalories = targetCalories - actualCalories;
    final debtProtein = targetProtein - actualProtein;
    final debtCarbs = targetCarbs - actualCarbs;
    final debtFats = targetFats - actualFats;

    // Spread debt across remaining days
    final adjustCalories = (debtCalories / daysRemaining).round();
    final adjustProtein = (debtProtein / daysRemaining).round();
    final adjustCarbs = (debtCarbs / daysRemaining).round();
    final adjustFats = (debtFats / daysRemaining).round();

    // New dynamic goals
    final newCalories = profile.dailyCalories + adjustCalories;
    final newProtein = profile.dailyProtein + adjustProtein;
    final newCarbs = profile.dailyCarbs + adjustCarbs;
    final newFats = profile.dailyFats + adjustFats;

    // Apply ±20% safety cap
    final cappedCalories = _cap(newCalories, profile.dailyCalories);
    final cappedProtein = _cap(newProtein, profile.dailyProtein);
    final cappedCarbs = _cap(newCarbs, profile.dailyCarbs);
    final cappedFats = _cap(newFats, profile.dailyFats);

    await ProfileRepository.update({
      'dynamicCalories': cappedCalories,
      'dynamicProtein': cappedProtein,
      'dynamicCarbs': cappedCarbs,
      'dynamicFats': cappedFats,
      'rebalancerLastRun': today,
    });
  }

  // ±20% cap — clamps new goal between 80% and 120% of base
  static int _cap(int newGoal, int baseGoal) {
    final min = (baseGoal * 0.8).round();
    final max = (baseGoal * 1.2).round();
    return newGoal.clamp(min, max);
  }

  static String _dateStr(DateTime d) =>
      '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
}
