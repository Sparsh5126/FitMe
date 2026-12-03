import 'dart:convert';

import 'package:fitme/core/ai/gemini_client.dart';
import 'package:fitme/core/models/workout.dart';
import 'package:fitme/features/workout/models/workout_plan.dart';
import 'package:fitme/features/workout/services/strength_stats.dart';

/// AI feedback on logged training, built on locally computed facts.
class TrainingAnalysis {
  final String summary;
  final List<String> highlights;
  final List<String> suggestions;

  const TrainingAnalysis({
    required this.summary,
    required this.highlights,
    required this.suggestions,
  });

  factory TrainingAnalysis.fromMap(Map<String, dynamic> m) => TrainingAnalysis(
    summary: (m['summary'] ?? '').toString().trim(),
    highlights: _strings(m['highlights']),
    suggestions: _strings(m['suggestions']),
  );

  static List<String> _strings(Object? v) => v is List
      ? v.map((e) => e.toString().trim()).where((s) => s.isNotEmpty).toList()
      : const [];
}

abstract final class WorkoutAiService {
  static const _safety =
      'Never give medical advice. If the user mentions pain or injury, tell them '
      'to work around it and see a qualified professional; do not program '
      'through it.';

  // ── Plans ────────────────────────────────────────────────────────────────
  static Future<WorkoutPlan> generatePlan(PlanRequest r) async {
    final prompt =
        '''
You are an experienced strength coach. Write a weekly gym plan.

Goal: ${r.goal}
Training days per week: ${r.daysPerWeek}
Session length: about ${r.minutes} minutes including warm-up
Experience: ${r.level}
Equipment: ${r.equipment}
Notes from the user: ${r.notes.isEmpty ? 'none' : r.notes}

Rules:
- Exactly ${r.daysPerWeek} days. Give each a short name ("Day 1 · Upper") and a focus.
- Pick exercises that fit the equipment and experience level. Use common names.
- Fit the session length: about 4–7 exercises per day.
- reps is a string such as "6–8", "10–12" or "30 s". restSeconds is a number.
- notes per exercise: one short coaching cue, or empty.
- overview: 2–3 sentences on how the week is structured and why.
- progression: 2–3 sentences on how to progress week to week (e.g. double progression).
- $_safety
''';
    final json = await GeminiClient.generateJson(
      prompt: prompt,
      tag: 'Workout Plan',
      schema: {
        'type': 'OBJECT',
        'properties': {
          'title': {'type': 'STRING'},
          'overview': {'type': 'STRING'},
          'progression': {'type': 'STRING'},
          'days': {
            'type': 'ARRAY',
            'items': {
              'type': 'OBJECT',
              'properties': {
                'name': {'type': 'STRING'},
                'focus': {'type': 'STRING'},
                'exercises': {
                  'type': 'ARRAY',
                  'items': {
                    'type': 'OBJECT',
                    'properties': {
                      'name': {'type': 'STRING'},
                      'sets': {'type': 'INTEGER'},
                      'reps': {'type': 'STRING'},
                      'restSeconds': {'type': 'INTEGER'},
                      'notes': {'type': 'STRING'},
                    },
                    'required': ['name', 'sets', 'reps', 'restSeconds'],
                  },
                },
              },
              'required': ['name', 'exercises'],
            },
          },
        },
        'required': ['title', 'overview', 'progression', 'days'],
      },
    );
    final plan = WorkoutPlan.fromAi(json, r);
    if (plan == null) {
      throw const GeminiException(
        "The AI didn't return a usable plan. Please try again.",
      );
    }
    return plan;
  }

  // ── Analysis ─────────────────────────────────────────────────────────────

  /// Whole training history (the most-trained exercises).
  static Future<TrainingAnalysis> analyzeHistory(StrengthSummary s) => _analyze(
    task:
        'Review this lifter\'s recent training. Point out progress, PRs, '
        'stalled lifts, and how weekly volume is trending.',
    facts: {
      'workouts': s.workoutCount,
      'weeklyVolumeKg': s.weeklyVolume,
      'exercises': [for (final e in s.exercises.take(12)) _exerciseFacts(e)],
    },
  );

  /// One exercise across sessions.
  static Future<TrainingAnalysis> analyzeExercise(ExerciseTrend e) => _analyze(
    task:
        'Review the history of one exercise: "${e.name}". Judge the trend, say '
        'whether it is progressing or stalled, and give the next 2–3 sessions '
        'concrete targets (weight × reps).',
    facts: _exerciseFacts(e, sessions: 12),
  );

  /// One workout's sets, compared with each exercise's earlier best.
  static Future<TrainingAnalysis> analyzeSession(
    Workout w,
    StrengthSummary history,
  ) {
    final byName = {for (final e in history.exercises) e.name.toLowerCase(): e};
    return _analyze(
      task:
          'Review one workout (${w.dateString}, ${w.name}). For each exercise, '
          'compare today\'s sets with earlier sessions, comment on set quality '
          '(rep drop-off, load choice), and suggest what to do next time.',
      facts: {
        'durationMin': w.durationMinutes,
        'exercises': [
          for (final ex in w.exercises)
            {
              'name': ex.name,
              'sets': [for (final s in StrengthStats.setsOf(ex)) s.label],
              'earlierBest': () {
                final t = byName[ex.name.trim().toLowerCase()];
                final earlier = t?.sessions.where(
                  (x) => x.timestamp < w.startTimestamp,
                );
                if (earlier == null || earlier.isEmpty) {
                  return 'first time logged';
                }
                final best = earlier.reduce(
                  (a, b) => b.bestE1rm > a.bestE1rm ? b : a,
                );
                return '${best.topSet.label} on ${best.date}';
              }(),
            },
        ],
      },
    );
  }

  static Map<String, dynamic> _exerciseFacts(
    ExerciseTrend e, {
    int sessions = 6,
  }) {
    final recent = e.sessions.skip(
      e.sessions.length > sessions ? e.sessions.length - sessions : 0,
    );
    final change = e.recentChange;
    return {
      'name': e.name,
      'sessionsLogged': e.sessions.length,
      'bestSet': e.bestSet.label,
      if (!e.isBodyweight) 'bestEstimated1RmKg': e.bestE1rm.round(),
      if (change != null) 'recentChangePct': (change * 100).round(),
      'stalled': e.isStalled,
      'recent': [
        for (final s in recent)
          {
            'date': s.date,
            'sets': s.sets.map((x) => x.label).join(', '),
            if (s.isPr && s != e.sessions.first) 'pr': true,
          },
      ],
    };
  }

  static Future<TrainingAnalysis> _analyze({
    required String task,
    required Object facts,
  }) async {
    final prompt =
        '''
You are a concise, practical strength coach. $task
The numbers below were computed on the user's phone from their own logs; trust
them and don't invent data that isn't there. Estimated 1RMs use the Epley
formula and are rough above 10 reps. Speak to the user directly ("you").
Keep summary to 2–3 sentences, 2–4 highlights, 2–4 specific suggestions.
$_safety

Data:
${const JsonEncoder.withIndent(' ').convert(facts)}
''';
    final json = await GeminiClient.generateJson(
      prompt: prompt,
      tag: 'Workout Analysis',
      temperature: 0.2,
      schema: {
        'type': 'OBJECT',
        'properties': {
          'summary': {'type': 'STRING'},
          'highlights': {
            'type': 'ARRAY',
            'items': {'type': 'STRING'},
          },
          'suggestions': {
            'type': 'ARRAY',
            'items': {'type': 'STRING'},
          },
        },
        'required': ['summary', 'highlights', 'suggestions'],
      },
    );
    final result = TrainingAnalysis.fromMap(json);
    if (result.summary.isEmpty && result.suggestions.isEmpty) {
      throw const GeminiException(
        "The AI didn't return an analysis. Please try again.",
      );
    }
    return result;
  }
}
