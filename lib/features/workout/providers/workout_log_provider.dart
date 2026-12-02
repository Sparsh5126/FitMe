import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:fitme/core/models/exercise.dart';
import 'package:fitme/core/models/workout.dart';
import 'package:fitme/core/storage/local_store.dart';
import 'package:fitme/features/consistency/providers/consistency_provider.dart';
import 'package:fitme/features/dashboard/providers/user_provider.dart';
import 'package:fitme/features/nutrition/models/food_item.dart';
import 'package:fitme/features/nutrition/providers/nutrition_provider.dart';
import 'package:fitme/features/workout/data/exercise_catalog.dart';
import 'package:fitme/features/workout/repositories/workout_repository.dart';
import 'package:fitme/features/workout/services/calorie_estimator.dart';

final _repo = WorkoutRepository();

/// Completed workouts on the date selected in the home calendar.
final dayWorkoutsProvider = StreamProvider<List<Workout>>((ref) {
  final date = FoodItem.dateFor(ref.watch(selectedDateProvider));
  return LocalStore.watch(StoreKeys.workouts).map(
    (rows) =>
        rows
            .map(Workout.fromMap)
            .where((w) => w.dateString == date && w.isCompleted)
            .toList()
          ..sort((a, b) => a.startTimestamp.compareTo(b.startTimestamp)),
  );
});

class WorkoutDayTotals {
  final int caloriesBurned;
  final int cardioMinutes;
  final int activeMinutes;
  const WorkoutDayTotals(
    this.caloriesBurned,
    this.cardioMinutes,
    this.activeMinutes,
  );
}

final workoutDayTotalsProvider = Provider<WorkoutDayTotals>((ref) {
  final workouts = ref.watch(dayWorkoutsProvider).value ?? const [];
  var kcal = 0, cardio = 0, active = 0;
  for (final w in workouts) {
    kcal += w.caloriesBurned;
    active += w.durationMinutes;
    if (w.isCardio) cardio += w.durationMinutes;
  }
  return WorkoutDayTotals(kcal, cardio, active);
});

/// Exercise library (one entry per exercise, holding PRs).
final exerciseLibraryProvider = StreamProvider<List<Exercise>>((ref) {
  return _repo.watchExerciseLibrary();
});

/// One logged set, as entered by the user.
class LoggedSet {
  final int reps;
  final double weightKg;
  const LoggedSet(this.reps, this.weightKg);
}

final workoutLogProvider = Provider<WorkoutLog>((ref) => WorkoutLog(ref));

/// Writes for the workout side. Every write lands on the date selected in the
/// home calendar, so past days can be back-filled.
class WorkoutLog {
  final Ref _ref;
  WorkoutLog(this._ref);

  double get _weightKg =>
      _ref.read(userProfileProvider).value?.weight ?? 70;

  String get _date => FoodItem.dateFor(_ref.read(selectedDateProvider));

  /// The quick log: intensity + duration, optional muscles and exercise count.
  Future<Workout> quickLog({
    required WorkoutKind kind,
    required WorkoutIntensity intensity,
    required int minutes,
    List<String> muscles = const [],
    int? exerciseCount,
    String? name,
  }) async {
    final now = DateTime.now().millisecondsSinceEpoch;
    final workout = Workout(
      id: 'workout_$now',
      name: name ?? _defaultName(kind, muscles),
      exercises: const [],
      dateString: _date,
      startTimestamp: now,
      endTimestamp: now,
      isCompleted: true,
      intensity: intensity,
      kind: kind,
      loggedMinutes: minutes,
      muscles: muscles,
      exerciseCount: exerciseCount,
      caloriesBurned: CalorieEstimator.estimate(
        kind: kind,
        intensity: intensity,
        minutes: minutes,
        weightKg: _weightKg,
      ),
    );
    await _repo.saveWorkout(workout);
    _refresh();
    return workout;
  }

  /// Adds one exercise with its sets to the day. Sets are appended to the
  /// day's latest strength session, or a new session is created. Updates PRs.
  Future<void> addExercise({
    required CatalogExercise exercise,
    required List<LoggedSet> sets,
    int? cardioMinutes,
  }) async {
    if (exercise.isCardio) {
      await quickLog(
        kind: WorkoutKind.cardio,
        intensity: WorkoutIntensity.standard,
        minutes: cardioMinutes ?? 30,
        name: exercise.name,
      );
      return;
    }

    final logged = Exercise(
      id: exercise.id,
      name: exercise.name,
      muscleGroup: exercise.muscle,
      isBodyweight: exercise.isBodyweight,
      sets: [
        for (var i = 0; i < sets.length; i++)
          ExerciseSet(
            setNumber: i + 1,
            targetReps: sets[i].reps,
            targetWeight: sets[i].weightKg,
            actualReps: sets[i].reps,
            actualWeight: sets[i].weightKg,
            status: SetStatus.completed,
          ),
      ],
    );

    final day = (_ref.read(dayWorkoutsProvider).value ?? const [])
        .where((w) => !w.isCardio)
        .toList();
    final base = day.isNotEmpty
        ? day.last
        : Workout(
            id: 'workout_${DateTime.now().millisecondsSinceEpoch}',
            name: 'Workout',
            exercises: const [],
            dateString: _date,
            isCompleted: true,
            loggedMinutes: 0,
          );

    final exercises = [...base.exercises, logged];
    final muscles = {...base.muscles, exercise.muscle}.toList();
    final totalSets = exercises.fold<int>(0, (s, e) => s + e.completedSets);
    final volume = exercises.fold<int>(0, (s, e) => s + e.totalVolume);
    // If the user never entered a duration, assume ~3 min per set incl. rest.
    final minutes = (base.loggedMinutes ?? 0) > 0 && base.exercises.isEmpty
        ? base.loggedMinutes!
        : totalSets * 3;

    final updated = base.copyWith(
      exercises: exercises,
      muscles: muscles,
      totalSets: totalSets,
      totalVolume: volume,
      loggedMinutes: minutes,
      exerciseCount: exercises.length,
      name: base.exercises.isEmpty && base.name == 'Workout'
          ? _defaultName(WorkoutKind.strength, muscles)
          : null,
      caloriesBurned: CalorieEstimator.estimate(
        kind: WorkoutKind.strength,
        intensity: base.intensity,
        minutes: minutes,
        weightKg: _weightKg,
      ),
    );
    await _repo.saveWorkout(updated);
    await _repo.updateExercisePR(logged.withUpdatedPR());
    _refresh();
  }

  Future<void> update(Workout workout) async {
    final recalculated = workout.copyWith(
      caloriesBurned: CalorieEstimator.estimate(
        kind: workout.kind,
        intensity: workout.intensity,
        minutes: workout.durationMinutes,
        weightKg: _weightKg,
      ),
    );
    await _repo.saveWorkout(recalculated);
    _refresh();
  }

  Future<void> delete(String id) async {
    await _repo.deleteWorkout(id);
    _refresh();
  }

  void _refresh() => _ref.invalidate(consistencySnapshotProvider);

  static String _defaultName(WorkoutKind kind, List<String> muscles) {
    if (kind == WorkoutKind.cardio) return 'Cardio';
    if (muscles.isEmpty) return 'Workout';
    return muscles.take(3).join(' · ');
  }
}
