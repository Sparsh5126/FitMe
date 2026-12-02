import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:fitme/features/dashboard/providers/user_provider.dart';
import 'package:fitme/features/nutrition/providers/nutrition_provider.dart';
import 'package:fitme/features/nutrition/repositories/nutrition_repository.dart';
import 'package:fitme/features/workout/repositories/workout_repository.dart';

/// Totals for the current calendar year, shown on the Insights summary card.
class YearSummary {
  final int year;
  final int daysLogged;
  final int proteinGoalDays;
  final int avgCalories;
  final int workouts;

  const YearSummary({
    required this.year,
    required this.daysLogged,
    required this.proteinGoalDays,
    required this.avgCalories,
    required this.workouts,
  });
}

final yearSummaryProvider = FutureProvider<YearSummary>((ref) async {
  ref.watch(nutritionProvider); // refresh after logging
  final profile = ref.watch(userProfileProvider).value;

  final now = DateTime.now();
  final jan1 = DateTime(now.year);
  final logs = await NutritionRepository().getLogsForRange(jan1, now);
  final workouts = await WorkoutRepository().getWorkoutsForRange(jan1, now);

  final caloriesByDay = <String, int>{};
  final proteinByDay = <String, int>{};
  for (final l in logs) {
    caloriesByDay[l.dateString] = (caloriesByDay[l.dateString] ?? 0) + l.calories;
    proteinByDay[l.dateString] = (proteinByDay[l.dateString] ?? 0) + l.protein;
  }

  // A day "hits" protein at 90% of the base goal, so a near miss still counts.
  final proteinGoal = profile?.dailyProtein ?? 0;
  final proteinDays = proteinGoal <= 0
      ? 0
      : proteinByDay.values.where((p) => p >= proteinGoal * 0.9).length;

  final days = caloriesByDay.length;
  final totalCalories = caloriesByDay.values.fold<int>(0, (s, c) => s + c);

  return YearSummary(
    year: now.year,
    daysLogged: days,
    proteinGoalDays: proteinDays,
    avgCalories: days == 0 ? 0 : (totalCalories / days).round(),
    workouts: workouts.length,
  );
});
