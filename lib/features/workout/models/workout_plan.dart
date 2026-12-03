/// An AI-generated training plan the user can save on-device.
class WorkoutPlan {
  final String id;
  final String title;
  final String overview;
  final String progression;
  final List<PlanDay> days;
  final PlanRequest request;
  final int createdAt;

  const WorkoutPlan({
    required this.id,
    required this.title,
    required this.overview,
    required this.progression,
    required this.days,
    required this.request,
    required this.createdAt,
  });

  /// Reads the model's JSON defensively. Returns null when nothing usable
  /// came back (no day with at least one named exercise).
  static WorkoutPlan? fromAi(Object? json, PlanRequest request, {int? now}) {
    if (json is! Map) return null;
    final days = <PlanDay>[];
    for (final d in _list(json['days'])) {
      final day = PlanDay.fromMap(d);
      if (day != null) days.add(day);
    }
    if (days.isEmpty) return null;
    final ts = now ?? DateTime.now().millisecondsSinceEpoch;
    return WorkoutPlan(
      id: 'plan_$ts',
      title: _str(json['title'], '${request.goal} plan'),
      overview: _str(json['overview'], ''),
      progression: _str(json['progression'], ''),
      days: days,
      request: request,
      createdAt: ts,
    );
  }

  factory WorkoutPlan.fromMap(Map<String, dynamic> m) => WorkoutPlan(
    id: m['id'] ?? '',
    title: m['title'] ?? 'Workout plan',
    overview: m['overview'] ?? '',
    progression: m['progression'] ?? '',
    days: _list(m['days']).map(PlanDay.fromMap).whereType<PlanDay>().toList(),
    request: PlanRequest.fromMap(Map<String, dynamic>.from(m['request'] ?? {})),
    createdAt: m['createdAt'] ?? 0,
  );

  Map<String, dynamic> toMap() => {
    'id': id,
    'title': title,
    'overview': overview,
    'progression': progression,
    'days': days.map((d) => d.toMap()).toList(),
    'request': request.toMap(),
    'createdAt': createdAt,
  };
}

class PlanDay {
  final String name;
  final String focus;
  final List<PlanExercise> exercises;

  const PlanDay({
    required this.name,
    required this.focus,
    required this.exercises,
  });

  static PlanDay? fromMap(Object? m) {
    if (m is! Map) return null;
    final exercises = <PlanExercise>[];
    for (final e in _list(m['exercises'])) {
      final ex = PlanExercise.fromMap(e);
      if (ex != null) exercises.add(ex);
    }
    if (exercises.isEmpty) return null;
    return PlanDay(
      name: _str(m['name'], 'Day'),
      focus: _str(m['focus'], ''),
      exercises: exercises,
    );
  }

  Map<String, dynamic> toMap() => {
    'name': name,
    'focus': focus,
    'exercises': exercises.map((e) => e.toMap()).toList(),
  };
}

class PlanExercise {
  final String name;
  final int sets;
  final String reps; // "8–12", "5", "30 s"
  final int restSeconds;
  final String notes;

  const PlanExercise({
    required this.name,
    required this.sets,
    required this.reps,
    required this.restSeconds,
    required this.notes,
  });

  static PlanExercise? fromMap(Object? m) {
    if (m is! Map) return null;
    final name = _str(m['name'], '');
    if (name.isEmpty) return null;
    return PlanExercise(
      name: name,
      sets: _int(m['sets'], 3).clamp(1, 10),
      reps: _str(m['reps'], '8–12'),
      restSeconds: _int(m['restSeconds'], 90).clamp(15, 600),
      notes: _str(m['notes'], ''),
    );
  }

  Map<String, dynamic> toMap() => {
    'name': name,
    'sets': sets,
    'reps': reps,
    'restSeconds': restSeconds,
    'notes': notes,
  };
}

/// What the user asked for; kept with the plan so it can be regenerated.
class PlanRequest {
  final String goal;
  final int daysPerWeek;
  final int minutes;
  final String level;
  final String equipment;
  final String notes;

  const PlanRequest({
    required this.goal,
    required this.daysPerWeek,
    required this.minutes,
    required this.level,
    required this.equipment,
    this.notes = '',
  });

  factory PlanRequest.fromMap(Map<String, dynamic> m) => PlanRequest(
    goal: m['goal'] ?? 'General fitness',
    daysPerWeek: m['daysPerWeek'] ?? 3,
    minutes: m['minutes'] ?? 60,
    level: m['level'] ?? 'Beginner',
    equipment: m['equipment'] ?? 'Full gym',
    notes: m['notes'] ?? '',
  );

  Map<String, dynamic> toMap() => {
    'goal': goal,
    'daysPerWeek': daysPerWeek,
    'minutes': minutes,
    'level': level,
    'equipment': equipment,
    'notes': notes,
  };
}

List<Object?> _list(Object? v) => v is List ? v : const [];

String _str(Object? v, String fallback) {
  if (v == null) return fallback;
  final s = v.toString().trim();
  return s.isEmpty ? fallback : s;
}

int _int(Object? v, int fallback) {
  if (v is num) return v.round();
  if (v is String) {
    final m = RegExp(r'\d+').firstMatch(v);
    if (m != null) return int.parse(m.group(0)!);
  }
  return fallback;
}
