import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:fitme/core/models/workout.dart';
import 'package:fitme/features/consistency/models/consistency_models.dart';
import 'package:fitme/features/consistency/services/consistency_engine.dart';
import 'package:fitme/features/dashboard/providers/user_provider.dart';
import 'package:fitme/features/nutrition/models/food_item.dart';
import 'package:fitme/features/nutrition/providers/nutrition_provider.dart';
import 'package:fitme/features/nutrition/repositories/nutrition_repository.dart';
import 'package:fitme/features/workout/repositories/workout_repository.dart';

final consistencyEngineProvider = Provider<ConsistencyEngine>((ref) {
  return ConsistencyEngine();
});

/// Streak, streak level, momentum and active-day counts over the last 90 days.
/// Single source of truth for Home, Streak and Insights.
final consistencySnapshotProvider = FutureProvider<ConsistencySnapshot>((
  ref,
) async {
  final engine = ref.watch(consistencyEngineProvider);
  final profile = ref.watch(userProfileProvider).value;

  // Recalculate whenever today's logs change.
  ref.watch(nutritionProvider);

  final now = DateTime.now();
  final start = now.subtract(const Duration(days: 89));

  final logs = await NutritionRepository().getLogsForRange(start, now);
  List<Workout> workouts = [];
  try {
    workouts = await WorkoutRepository().getWorkoutsForRange(start, now);
  } catch (e) {
    debugPrint('[ConsistencySnapshot] workouts unavailable: $e');
  }

  final logsByDay = <String, List<FoodItem>>{};
  for (final log in logs) {
    logsByDay.putIfAbsent(log.dateString, () => []).add(log);
  }
  final workoutsByDay = <String, List<Workout>>{};
  for (final w in workouts) {
    workoutsByDay.putIfAbsent(w.dateString, () => []).add(w);
  }

  // Uses current goals for every day; historical goal snapshots aren't stored.
  final goals = <String, Map<String, double>>{};
  if (profile != null) {
    for (final day in logsByDay.keys) {
      goals[day] = {
        'calories': profile.dynamicCalories.toDouble(),
        'protein': profile.dynamicProtein.toDouble(),
      };
    }
  }

  return engine.calculateSnapshot(
    historicalLogs: logsByDay,
    historicalWorkouts: workoutsByDay,
    dailyGoals: goals,
  );
});
