import 'package:fitme/core/storage/local_store.dart';
import 'package:fitme/core/models/workout.dart';
import 'package:fitme/core/models/exercise.dart';

/// Workouts and the per-exercise library (with PRs), stored on-device.
class WorkoutRepository {
  static const _workouts = StoreKeys.workouts;
  static const _exercises = StoreKeys.exercises;

  static List<Workout> _toWorkouts(List<Map<String, dynamic>> rows) =>
      rows.map(Workout.fromMap).toList();

  static List<Exercise> _toExercises(List<Map<String, dynamic>> rows) =>
      rows.map(Exercise.fromMap).toList()
        ..sort((a, b) => a.name.compareTo(b.name));

  // ─────────────────────────────────────────
  // WORKOUTS
  // ─────────────────────────────────────────

  /// Today's unfinished workout, if any.
  Stream<Workout?> watchActiveWorkout() {
    return LocalStore.watch(_workouts).map((rows) {
      final today = _today();
      return _toWorkouts(rows)
          .where((w) => w.dateString == today && !w.isCompleted)
          .firstOrNull;
    });
  }

  Stream<List<Workout>> watchWorkoutHistory() {
    return LocalStore.watch(_workouts).map((rows) {
      final done = _toWorkouts(rows).where((w) => w.isCompleted).toList()
        ..sort((a, b) => b.startTimestamp.compareTo(a.startTimestamp));
      return done.take(50).toList();
    });
  }

  Future<Workout?> getWorkoutById(String id) async {
    final data = await LocalStore.get(_workouts, id);
    return data == null ? null : Workout.fromMap(data);
  }

  Future<List<Workout>> getWorkoutsForDate(String dateString) async {
    return _toWorkouts(await LocalStore.all(_workouts))
        .where((w) => w.dateString == dateString && w.isCompleted)
        .toList();
  }

  Future<List<Workout>> getWorkoutsForRange(
    DateTime start,
    DateTime end,
  ) async {
    final startStr = _dateFor(start);
    final endStr = _dateFor(end);
    return _toWorkouts(await LocalStore.all(_workouts))
        .where(
          (w) =>
              w.isCompleted &&
              w.dateString.compareTo(startStr) >= 0 &&
              w.dateString.compareTo(endStr) <= 0,
        )
        .toList();
  }

  /// Creates a new workout session.
  Future<Workout> createWorkout(String name) async {
    final id = 'workout_${DateTime.now().millisecondsSinceEpoch}';
    final workout = Workout(id: id, name: name, exercises: []);
    await LocalStore.put(_workouts, id, workout.toMap());
    return workout;
  }

  /// Saves full workout state (called often during an active session).
  Future<void> saveWorkout(Workout workout) =>
      LocalStore.put(_workouts, workout.id, workout.toMap());

  /// Marks a workout complete, computes totals and updates exercise PRs.
  Future<Workout> completeWorkout(Workout workout) async {
    int totalVolume = 0;
    int totalSets = 0;

    for (final ex in workout.exercises) {
      totalVolume += ex.totalVolume;
      totalSets += ex.completedSets;
    }

    final completed = workout.copyWith(
      isCompleted: true,
      endTimestamp: DateTime.now().millisecondsSinceEpoch,
      totalVolume: totalVolume,
      totalSets: totalSets,
    );

    await LocalStore.put(_workouts, completed.id, completed.toMap());

    for (final ex in workout.exercises) {
      await updateExercisePR(ex.withUpdatedPR());
    }

    return completed;
  }

  Future<void> deleteWorkout(String id) => LocalStore.delete(_workouts, id);

  // ─────────────────────────────────────────
  // EXERCISES (persist across sessions; hold PRs)
  // ─────────────────────────────────────────

  Stream<List<Exercise>> watchExerciseLibrary() =>
      LocalStore.watch(_exercises).map(_toExercises);

  Future<List<Exercise>> getExerciseLibrary() async =>
      _toExercises(await LocalStore.all(_exercises));

  Future<void> saveExercise(Exercise exercise) =>
      LocalStore.put(_exercises, exercise.id, exercise.toMap());

  Future<void> deleteExercise(String id) => LocalStore.delete(_exercises, id);

  Future<void> updateProgressionLevel(String exerciseId, int newLevel) =>
      LocalStore.merge(_exercises, exerciseId, {
        'currentProgressionLevel': newLevel,
      });

  Future<void> updateExercisePR(Exercise exercise) async {
    final existing = await LocalStore.get(_exercises, exercise.id);
    if (existing == null) {
      await LocalStore.put(_exercises, exercise.id, exercise.toMap());
      return;
    }

    final existingPrReps = existing['prReps'] as int? ?? 0;
    final existingPrWeight = (existing['prWeight'] as num?)?.toDouble() ?? 0;

    final updates = <String, dynamic>{};
    if ((exercise.prReps ?? 0) > existingPrReps) {
      updates['prReps'] = exercise.prReps;
    }
    if ((exercise.prWeight ?? 0) > existingPrWeight) {
      updates['prWeight'] = exercise.prWeight;
    }

    if (updates.isNotEmpty) {
      await LocalStore.merge(_exercises, exercise.id, updates);
    }
  }

  // ─────────────────────────────────────────
  // VOLUME HISTORY (for insights)
  // ─────────────────────────────────────────
  Future<Map<String, int>> getWeeklyVolume() async {
    final now = DateTime.now();
    final monday = now.subtract(Duration(days: now.weekday - 1));
    final workouts = await getWorkoutsForRange(monday, now);

    final result = <String, int>{};
    for (final w in workouts) {
      result[w.dateString] = (result[w.dateString] ?? 0) + w.totalVolume;
    }
    return result;
  }

  static String _today() {
    final now = DateTime.now();
    return _dateFor(now);
  }

  static String _dateFor(DateTime d) =>
      '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
}
