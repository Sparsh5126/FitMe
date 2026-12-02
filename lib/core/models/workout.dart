import 'package:fitme/core/models/exercise.dart';

/// How hard a session felt. Drives the calorie estimate.
enum WorkoutIntensity { low, standard, heavy }

/// Strength sessions count towards volume; cardio sessions count towards the
/// cardio meter.
enum WorkoutKind { strength, cardio }

extension WorkoutIntensityLabel on WorkoutIntensity {
  String get label => switch (this) {
    WorkoutIntensity.low => 'Low',
    WorkoutIntensity.standard => 'Standard',
    WorkoutIntensity.heavy => 'Heavy',
  };
}

extension WorkoutKindLabel on WorkoutKind {
  String get label => switch (this) {
    WorkoutKind.strength => 'Strength',
    WorkoutKind.cardio => 'Cardio',
  };
}

class Workout {
  final String id;
  final String name;
  final List<Exercise> exercises;
  final String dateString; // YYYY-MM-DD
  final int startTimestamp;
  final int? endTimestamp;
  final bool isCompleted;
  final int totalVolume; // sum of all reps × weight across session
  final int totalSets;
  final String notes;

  // ── Quick-log fields ────────────────────────────────────────────────────
  final WorkoutIntensity intensity;
  final WorkoutKind kind;

  /// Duration the user entered. When null, falls back to start/end timestamps.
  final int? loggedMinutes;

  /// Muscle groups trained (optional, strength only).
  final List<String> muscles;

  /// Number of exercises the user says they did, when they didn't list them.
  final int? exerciseCount;

  /// Estimated calories burned. An estimate only: it never changes food
  /// targets or the re-balancer.
  final int caloriesBurned;

  Workout({
    required this.id,
    required this.name,
    required this.exercises,
    String? dateString,
    int? startTimestamp,
    this.endTimestamp,
    this.isCompleted = false,
    this.totalVolume = 0,
    this.totalSets = 0,
    this.notes = '',
    this.intensity = WorkoutIntensity.standard,
    this.kind = WorkoutKind.strength,
    this.loggedMinutes,
    this.muscles = const [],
    this.exerciseCount,
    this.caloriesBurned = 0,
  }) : dateString = dateString ?? _today(),
       startTimestamp = startTimestamp ?? DateTime.now().millisecondsSinceEpoch;

  static String _today() {
    final now = DateTime.now();
    return '${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';
  }

  int get durationMinutes {
    if (loggedMinutes != null) return loggedMinutes!;
    if (endTimestamp == null) return 0;
    return ((endTimestamp! - startTimestamp) / 60000).round();
  }

  bool get isCardio => kind == WorkoutKind.cardio;

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'exercises': exercises.map((e) => e.toMap()).toList(),
      'dateString': dateString,
      'startTimestamp': startTimestamp,
      'endTimestamp': endTimestamp,
      'isCompleted': isCompleted,
      'totalVolume': totalVolume,
      'totalSets': totalSets,
      'notes': notes,
      'intensity': intensity.name,
      'kind': kind.name,
      'loggedMinutes': loggedMinutes,
      'muscles': muscles,
      'exerciseCount': exerciseCount,
      'caloriesBurned': caloriesBurned,
    };
  }

  factory Workout.fromMap(Map<String, dynamic> map) {
    return Workout(
      id: map['id'] ?? '',
      name: map['name'] ?? 'Workout',
      exercises: (map['exercises'] as List? ?? [])
          .map((e) => Exercise.fromMap(Map<String, dynamic>.from(e as Map)))
          .toList(),
      dateString: map['dateString'] ?? _today(),
      startTimestamp:
          map['startTimestamp'] ?? DateTime.now().millisecondsSinceEpoch,
      endTimestamp: map['endTimestamp'],
      isCompleted: map['isCompleted'] ?? false,
      totalVolume: map['totalVolume'] ?? 0,
      totalSets: map['totalSets'] ?? 0,
      notes: map['notes'] ?? '',
      intensity: WorkoutIntensity.values.asNameMap()[map['intensity']] ??
          WorkoutIntensity.standard,
      kind: WorkoutKind.values.asNameMap()[map['kind']] ?? WorkoutKind.strength,
      loggedMinutes: map['loggedMinutes'] as int?,
      muscles: List<String>.from(map['muscles'] as List? ?? const []),
      exerciseCount: map['exerciseCount'] as int?,
      caloriesBurned: map['caloriesBurned'] as int? ?? 0,
    );
  }

  Workout copyWith({
    List<Exercise>? exercises,
    int? endTimestamp,
    bool? isCompleted,
    int? totalVolume,
    int? totalSets,
    String? notes,
    String? name,
    WorkoutIntensity? intensity,
    WorkoutKind? kind,
    int? loggedMinutes,
    List<String>? muscles,
    int? exerciseCount,
    int? caloriesBurned,
  }) {
    return Workout(
      id: id,
      name: name ?? this.name,
      exercises: exercises ?? this.exercises,
      dateString: dateString,
      startTimestamp: startTimestamp,
      endTimestamp: endTimestamp ?? this.endTimestamp,
      isCompleted: isCompleted ?? this.isCompleted,
      totalVolume: totalVolume ?? this.totalVolume,
      totalSets: totalSets ?? this.totalSets,
      notes: notes ?? this.notes,
      intensity: intensity ?? this.intensity,
      kind: kind ?? this.kind,
      loggedMinutes: loggedMinutes ?? this.loggedMinutes,
      muscles: muscles ?? this.muscles,
      exerciseCount: exerciseCount ?? this.exerciseCount,
      caloriesBurned: caloriesBurned ?? this.caloriesBurned,
    );
  }
}
