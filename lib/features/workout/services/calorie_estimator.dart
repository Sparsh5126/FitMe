import 'package:fitme/core/models/workout.dart';

/// Rough calorie burn using MET values:
/// `kcal = MET × body weight (kg) × hours`.
///
/// MET values are rounded from the Compendium of Physical Activities
/// (Ainsworth et al., 2011):
/// * resistance training: light ≈ 3.5, general ≈ 5.0, vigorous ≈ 6.0
/// * cardio: light ≈ 4.0, moderate ≈ 7.0, vigorous ≈ 10.0
///
/// This can easily be off by 30–50% for an individual, so the result is shown
/// for information only and never feeds into food targets.
class CalorieEstimator {
  CalorieEstimator._();

  static double met(WorkoutKind kind, WorkoutIntensity intensity) =>
      switch ((kind, intensity)) {
        (WorkoutKind.strength, WorkoutIntensity.low) => 3.5,
        (WorkoutKind.strength, WorkoutIntensity.standard) => 5.0,
        (WorkoutKind.strength, WorkoutIntensity.heavy) => 6.0,
        (WorkoutKind.cardio, WorkoutIntensity.low) => 4.0,
        (WorkoutKind.cardio, WorkoutIntensity.standard) => 7.0,
        (WorkoutKind.cardio, WorkoutIntensity.heavy) => 10.0,
      };

  static int estimate({
    required WorkoutKind kind,
    required WorkoutIntensity intensity,
    required int minutes,
    required double weightKg,
  }) {
    if (minutes <= 0 || weightKg <= 0) return 0;
    return (met(kind, intensity) * weightKg * minutes / 60).round();
  }
}
