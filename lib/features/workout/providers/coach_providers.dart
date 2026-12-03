import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:fitme/core/models/workout.dart';
import 'package:fitme/core/storage/local_store.dart';
import 'package:fitme/features/workout/models/workout_plan.dart';
import 'package:fitme/features/workout/services/strength_stats.dart';

/// Every finished workout, oldest first.
final completedWorkoutsProvider = StreamProvider<List<Workout>>((ref) {
  return LocalStore.watch(StoreKeys.workouts).map(
    (rows) =>
        rows.map(Workout.fromMap).where((w) => w.isCompleted).toList()
          ..sort((a, b) => a.startTimestamp.compareTo(b.startTimestamp)),
  );
});

/// PRs, trends and volume, computed on-device from the logs.
final strengthSummaryProvider = Provider<AsyncValue<StrengthSummary>>((ref) {
  return ref.watch(completedWorkoutsProvider).whenData(StrengthStats.compute);
});

/// Saved AI plans, newest first.
final savedPlansProvider = StreamProvider<List<WorkoutPlan>>((ref) {
  return LocalStore.watch(StoreKeys.workoutPlans).map(
    (rows) =>
        rows.map(WorkoutPlan.fromMap).toList()
          ..sort((a, b) => b.createdAt.compareTo(a.createdAt)),
  );
});

abstract final class PlanStore {
  static Future<void> save(WorkoutPlan plan) =>
      LocalStore.put(StoreKeys.workoutPlans, plan.id, plan.toMap());

  static Future<void> delete(String id) =>
      LocalStore.delete(StoreKeys.workoutPlans, id);
}
