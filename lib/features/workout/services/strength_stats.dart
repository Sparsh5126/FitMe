import 'package:fitme/core/models/exercise.dart';
import 'package:fitme/core/models/workout.dart';

/// Estimated one-rep max (Epley). Reliable up to ~10 reps; past that it
/// overestimates, so callers treat high-rep sets as rough.
double epley1Rm(double weight, int reps) {
  if (weight <= 0 || reps <= 0) return 0;
  if (reps == 1) return weight;
  return weight * (1 + reps / 30);
}

/// One logged set, flattened.
class LoggedSet {
  final double weight; // kg, 0 = bodyweight
  final int reps;
  const LoggedSet(this.weight, this.reps);

  double get e1rm => epley1Rm(weight, reps);
  int get volume => weight > 0 ? (weight * reps).round() : reps;
  String get label => weight > 0 ? '${_kg(weight)} kg × $reps' : '$reps reps';
}

/// The best of one exercise in one workout.
class SessionBest {
  final String date; // YYYY-MM-DD
  final int timestamp;
  final List<LoggedSet> sets;
  final bool isPr; // beat every earlier session

  const SessionBest({
    required this.date,
    required this.timestamp,
    required this.sets,
    required this.isPr,
  });

  LoggedSet get topSet => sets.reduce((a, b) => _score(b) > _score(a) ? b : a);
  double get bestE1rm => topSet.e1rm;
  int get volume => sets.fold(0, (s, x) => s + x.volume);
  int get maxReps => sets.fold(0, (m, x) => x.reps > m ? x.reps : m);
}

class ExerciseTrend {
  final String name;
  final List<SessionBest> sessions; // oldest first
  const ExerciseTrend(this.name, this.sessions);

  bool get isBodyweight =>
      sessions.every((s) => s.sets.every((x) => x.weight <= 0));
  SessionBest get latest => sessions.last;

  /// Heaviest-equivalent set ever (or most reps, for bodyweight).
  LoggedSet get bestSet => sessions
      .map((s) => s.topSet)
      .reduce((a, b) => _score(b) > _score(a) ? b : a);

  double get bestE1rm => bestSet.e1rm;
  List<SessionBest> get prSessions => sessions.where((s) => s.isPr).toList();

  /// No new best in the last 3 sessions, with enough history to judge.
  bool get isStalled {
    if (sessions.length < 4) return false;
    return sessions.skip(sessions.length - 3).every((s) => !s.isPr);
  }

  /// Change in best e1RM (or reps) from the first to the last of up to the
  /// last 6 sessions, as a fraction. Null with fewer than 2 sessions.
  double? get recentChange {
    if (sessions.length < 2) return null;
    final window = sessions
        .skip(sessions.length > 6 ? sessions.length - 6 : 0)
        .toList();
    final a = _score(window.first.topSet), b = _score(window.last.topSet);
    if (a <= 0) return null;
    return (b - a) / a;
  }
}

class StrengthSummary {
  final List<ExerciseTrend> exercises; // most-trained first
  final Map<String, int> weeklyVolume; // Monday date -> volume, oldest first
  final int workoutCount;

  const StrengthSummary({
    required this.exercises,
    required this.weeklyVolume,
    required this.workoutCount,
  });

  bool get isEmpty => exercises.isEmpty;

  List<({String exercise, SessionBest session})> recentPrs({
    required DateTime now,
    int days = 14,
  }) {
    final cutoff = _date(now.subtract(Duration(days: days)));
    return [
      for (final e in exercises)
        for (final s in e.sessions)
          if (s.isPr && s.date.compareTo(cutoff) >= 0 && e.sessions.first != s)
            (exercise: e.name, session: s),
    ]..sort((a, b) => b.session.date.compareTo(a.session.date));
  }

  List<ExerciseTrend> get stalled =>
      exercises.where((e) => e.isStalled).toList();
}

abstract final class StrengthStats {
  /// Strength workouts only; skipped sets and sets without reps are ignored.
  static StrengthSummary compute(List<Workout> workouts) {
    final strength = workouts.where((w) => !w.isCardio).toList()
      ..sort((a, b) => a.startTimestamp.compareTo(b.startTimestamp));

    final byName = <String, ({String name, List<SessionBest> sessions})>{};
    final weekly = <String, int>{};
    for (final w in strength) {
      for (final ex in w.exercises) {
        final sets = setsOf(ex);
        if (sets.isEmpty) continue;
        final key = ex.name.trim().toLowerCase();
        final entry = byName.putIfAbsent(
          key,
          () => (name: ex.name.trim(), sessions: []),
        );
        final prevBest = entry.sessions.fold<double>(
          0,
          (m, s) => _score(s.topSet) > m ? _score(s.topSet) : m,
        );
        final session = SessionBest(
          date: w.dateString,
          timestamp: w.startTimestamp,
          sets: sets,
          isPr: false,
        );
        entry.sessions.add(
          SessionBest(
            date: w.dateString,
            timestamp: w.startTimestamp,
            sets: sets,
            isPr: _score(session.topSet) > prevBest,
          ),
        );
        final week = _monday(w.dateString);
        weekly[week] = (weekly[week] ?? 0) + session.volume;
      }
    }

    final exercises =
        [
          for (final e in byName.values) ExerciseTrend(e.name, e.sessions),
        ]..sort((a, b) {
          final c = b.sessions.length.compareTo(a.sessions.length);
          return c != 0 ? c : b.latest.timestamp.compareTo(a.latest.timestamp);
        });

    final weeks = weekly.keys.toList()..sort();
    return StrengthSummary(
      exercises: exercises,
      weeklyVolume: {for (final k in weeks) k: weekly[k]!},
      workoutCount: strength
          .where((w) => w.exercises.any((e) => setsOf(e).isNotEmpty))
          .length,
    );
  }

  /// The sets a user actually did: actual values when logged, else targets.
  static List<LoggedSet> setsOf(Exercise ex) => [
    for (final s in ex.sets)
      if (s.status != SetStatus.skipped && (s.actualReps ?? s.targetReps) > 0)
        LoggedSet(
          s.actualWeight ?? s.targetWeight,
          s.actualReps ?? s.targetReps,
        ),
  ];
}

/// Comparable "how strong was this set": e1RM when weighted, reps otherwise.
double _score(LoggedSet s) => s.weight > 0 ? s.e1rm : s.reps.toDouble();

String _kg(double w) =>
    w == w.roundToDouble() ? '${w.toInt()}' : w.toStringAsFixed(1);

String _date(DateTime d) =>
    '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

String _monday(String date) {
  final d = DateTime.tryParse(date) ?? DateTime.now();
  return _date(DateTime(d.year, d.month, d.day - (d.weekday - 1)));
}
