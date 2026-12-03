import 'package:flutter_test/flutter_test.dart';

import 'package:fitme/core/models/exercise.dart';
import 'package:fitme/core/models/workout.dart';
import 'package:fitme/features/workout/models/workout_plan.dart';
import 'package:fitme/features/workout/services/strength_stats.dart';

Exercise _ex(String name, List<(double, int)> sets, {bool skipLast = false}) =>
    Exercise(
      id: name,
      name: name,
      muscleGroup: 'chest',
      sets: [
        for (var i = 0; i < sets.length; i++)
          ExerciseSet(
            setNumber: i + 1,
            targetReps: sets[i].$2,
            targetWeight: sets[i].$1,
            actualReps: sets[i].$2,
            actualWeight: sets[i].$1,
            status: skipLast && i == sets.length - 1
                ? SetStatus.skipped
                : SetStatus.completed,
          ),
      ],
    );

Workout _w(String date, List<Exercise> exercises, {bool cardio = false}) =>
    Workout(
      id: date,
      name: 'Session',
      exercises: exercises,
      dateString: date,
      startTimestamp: DateTime.parse(date).millisecondsSinceEpoch,
      isCompleted: true,
      kind: cardio ? WorkoutKind.cardio : WorkoutKind.strength,
    );

const _req = PlanRequest(
  goal: 'Strength',
  daysPerWeek: 3,
  minutes: 60,
  level: 'Beginner',
  equipment: 'Full gym',
);

void main() {
  group('epley1Rm', () {
    test('one rep is the weight itself', () => expect(epley1Rm(100, 1), 100));
    test('100 kg x 5 is about 116.7 kg', () {
      expect(epley1Rm(100, 5), closeTo(116.67, 0.01));
    });
    test('bodyweight or zero reps give 0', () {
      expect(epley1Rm(0, 10), 0);
      expect(epley1Rm(80, 0), 0);
    });
  });

  group('StrengthStats', () {
    final workouts = [
      _w('2026-11-02', [_ex('Bench Press', [(60, 8), (60, 7)])]),
      _w('2026-11-05', [_ex('Bench Press', [(62.5, 8)])]), // PR
      _w('2026-11-09', [_ex('Bench Press', [(62.5, 6)])]),
      _w('2026-11-12', [_ex('Bench Press', [(60, 8)])]),
      _w('2026-11-16', [_ex('bench press ', [(62.5, 7)])]), // same lift
      _w('2026-11-17', [_ex('Pull-ups', [(0, 8), (0, 10)])]),
      _w('2026-11-18', [], cardio: true),
    ];
    final s = StrengthStats.compute(workouts);
    final bench = s.exercises.firstWhere((e) => e.name == 'Bench Press');

    test('groups an exercise by name regardless of case and spacing', () {
      expect(bench.sessions, hasLength(5));
      expect(s.exercises, hasLength(2));
    });

    test('marks sessions that beat every earlier one as PRs', () {
      expect(
        bench.sessions.map((x) => x.isPr),
        [true, true, false, false, false],
      );
      expect(bench.bestSet.label, '62.5 kg × 8');
    });

    test('flags a lift with no PR in its last 3 sessions as stalled', () {
      expect(bench.isStalled, isTrue);
    });

    test('bodyweight exercises compare by reps', () {
      final pullups = s.exercises.firstWhere((e) => e.name == 'Pull-ups');
      expect(pullups.isBodyweight, isTrue);
      expect(pullups.bestSet.reps, 10);
    });

    test('recent PRs skip an exercise\'s first session', () {
      final prs = s.recentPrs(now: DateTime(2026, 11, 18), days: 30);
      expect(
        prs.map((p) => '${p.exercise} ${p.session.date}'),
        ['Bench Press 2026-11-05'],
      );
    });

    test('skipped sets are ignored and cardio is excluded', () {
      final t = StrengthStats.compute([
        _w('2026-11-01', [
          _ex('Squat', [(100, 5), (200, 5)], skipLast: true),
        ]),
      ]);
      expect(t.exercises.single.bestSet.weight, 100);
      expect(s.workoutCount, 6);
    });
  });

  group('WorkoutPlan.fromAi', () {
    test('parses a well-formed reply', () {
      final p = WorkoutPlan.fromAi({
        'title': 'Strength Base',
        'overview': 'Three full-body days.',
        'progression': 'Add 2.5 kg when you hit the top of the range.',
        'days': [
          {
            'name': 'Day 1',
            'focus': 'Full body',
            'exercises': [
              {'name': 'Squat', 'sets': 3, 'reps': '5', 'restSeconds': 180},
            ],
          },
        ],
      }, _req, now: 1);
      expect(p, isNotNull);
      expect(p!.days.single.exercises.single.name, 'Squat');
      expect(p.id, 'plan_1');
    });

    test('cleans up malformed values instead of failing', () {
      final p = WorkoutPlan.fromAi({
        'days': [
          {
            'exercises': [
              {'name': 'Row', 'sets': '4 sets', 'reps': null, 'restSeconds': 9999},
              {'name': '', 'sets': 3},
              'not a map',
              {'sets': 3},
            ],
          },
          {'name': 'Empty day', 'exercises': []},
          42,
        ],
      }, _req);
      expect(p, isNotNull);
      expect(p!.title, 'Strength plan');
      expect(p.days, hasLength(1));
      final ex = p.days.single.exercises.single;
      expect(ex.sets, 4);
      expect(ex.reps, '8–12');
      expect(ex.restSeconds, 600);
    });

    test('returns null when nothing usable came back', () {
      expect(WorkoutPlan.fromAi(null, _req), isNull);
      expect(WorkoutPlan.fromAi({'days': 'nope'}, _req), isNull);
      expect(WorkoutPlan.fromAi(['x'], _req), isNull);
    });

    test('round-trips through storage', () {
      final p = WorkoutPlan.fromAi({
        'title': 'T',
        'days': [
          {
            'name': 'D',
            'exercises': [
              {'name': 'Squat', 'sets': 3, 'reps': '5'},
            ],
          },
        ],
      }, _req, now: 7)!;
      final back = WorkoutPlan.fromMap(p.toMap());
      expect(back.days.single.exercises.single.reps, '5');
      expect(back.request.goal, 'Strength');
    });
  });
}
