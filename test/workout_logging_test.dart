import 'package:flutter_test/flutter_test.dart';

import 'package:fitme/core/models/workout.dart';
import 'package:fitme/features/workout/services/calorie_estimator.dart';
import 'package:fitme/features/workout/services/workout_text_parser.dart';

void main() {
  group('WorkoutTextParser', () {
    test('parses intensity, muscles and duration', () {
      final w = WorkoutTextParser.parse('heavy push day 60 min')!;
      expect(w.kind, WorkoutKind.strength);
      expect(w.intensity, WorkoutIntensity.heavy);
      expect(w.minutes, 60);
      expect(w.muscles, contains('Chest'));
    });

    test('parses cardio with hours', () {
      final w = WorkoutTextParser.parse('ran 1.5 hours easy')!;
      expect(w.kind, WorkoutKind.cardio);
      expect(w.intensity, WorkoutIntensity.low);
      expect(w.minutes, 90);
    });

    test('unambiguous words count without a duration', () {
      final w = WorkoutTextParser.parse('gym')!;
      expect(w.minutes, 45);
      expect(w.intensity, WorkoutIntensity.standard);
    });

    test('does not hijack food messages', () {
      expect(WorkoutTextParser.parse('chicken legs 200g'), isNull);
      expect(WorkoutTextParser.parse('2 eggs and toast'), isNull);
      expect(WorkoutTextParser.parse('light yogurt'), isNull);
      expect(WorkoutTextParser.parse('back bacon sandwich'), isNull);
    });

    test('/workout forces a workout', () {
      final w = WorkoutTextParser.parse('/workout')!;
      expect(w.kind, WorkoutKind.strength);
    });
  });

  group('CalorieEstimator', () {
    test('MET × kg × hours', () {
      // 5.0 MET × 70 kg × 1 h = 350
      expect(
        CalorieEstimator.estimate(
          kind: WorkoutKind.strength,
          intensity: WorkoutIntensity.standard,
          minutes: 60,
          weightKg: 70,
        ),
        350,
      );
      // 10 MET × 80 kg × 0.5 h = 400
      expect(
        CalorieEstimator.estimate(
          kind: WorkoutKind.cardio,
          intensity: WorkoutIntensity.heavy,
          minutes: 30,
          weightKg: 80,
        ),
        400,
      );
    });

    test('zero for missing inputs', () {
      expect(
        CalorieEstimator.estimate(
          kind: WorkoutKind.cardio,
          intensity: WorkoutIntensity.low,
          minutes: 0,
          weightKg: 70,
        ),
        0,
      );
    });
  });

  group('Workout model', () {
    test('quick-log fields survive a save/load round trip', () {
      final w = Workout(
        id: 'w1',
        name: 'Legs',
        exercises: const [],
        intensity: WorkoutIntensity.heavy,
        kind: WorkoutKind.strength,
        loggedMinutes: 50,
        muscles: const ['Legs', 'Glutes'],
        exerciseCount: 5,
        caloriesBurned: 300,
        isCompleted: true,
      );
      final back = Workout.fromMap(w.toMap());
      expect(back.intensity, WorkoutIntensity.heavy);
      expect(back.durationMinutes, 50);
      expect(back.muscles, ['Legs', 'Glutes']);
      expect(back.exerciseCount, 5);
      expect(back.caloriesBurned, 300);
    });

    test('old workouts without quick-log fields still load', () {
      final back = Workout.fromMap({
        'id': 'old',
        'name': 'Old',
        'exercises': [],
        'dateString': '2026-01-01',
        'startTimestamp': 0,
        'endTimestamp': 30 * 60000,
        'isCompleted': true,
      });
      expect(back.intensity, WorkoutIntensity.standard);
      expect(back.kind, WorkoutKind.strength);
      expect(back.durationMinutes, 30);
    });
  });
}
