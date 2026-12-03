import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:fitme/core/models/workout.dart';
import 'package:fitme/core/theme/app_theme.dart';
import 'package:fitme/core/widgets/grouped.dart';
import 'package:fitme/features/workout/providers/coach_providers.dart';
import 'package:fitme/features/workout/services/strength_stats.dart';
import 'package:fitme/features/workout/services/workout_ai_service.dart';
import 'package:fitme/features/workout/widgets/coach_widgets.dart';

String _kg(double v) =>
    v == v.roundToDouble() ? '${v.toInt()}' : v.toStringAsFixed(1);

String _pct(double f) => '${f >= 0 ? '+' : '−'}${(f.abs() * 100).round()}%';

/// PRs, trends and AI feedback on logged strength training.
class StrengthScreen extends ConsumerWidget {
  const StrengthScreen({super.key});

  static Future<void> open(BuildContext context) => Navigator.push(
    context,
    MaterialPageRoute(builder: (_) => const StrengthScreen()),
  );

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final summary = ref.watch(strengthSummaryProvider);
    final workouts =
        ref.watch(completedWorkoutsProvider).value ?? const <Workout>[];
    return Scaffold(
      backgroundColor: AppTheme.background,
      appBar: AppBar(title: const Text('Strength & PRs')),
      body: summary.when(
        loading: () =>
            const Center(child: CircularProgressIndicator.adaptive()),
        error: (e, _) => Center(child: Text("Couldn't load workouts: $e")),
        data: (s) =>
            s.isEmpty ? const _Empty() : _Body(summary: s, workouts: workouts),
      ),
    );
  }
}

class _Empty extends StatelessWidget {
  const _Empty();
  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(Space.s32),
      child: Text(
        'Log a strength workout with exercises, weights and reps to see PRs, '
        'trends and AI feedback here.',
        textAlign: TextAlign.center,
        style: AppTheme.text.bodySecondary.copyWith(height: 1.4),
      ),
    ),
  );
}

class _Body extends StatelessWidget {
  final StrengthSummary summary;
  final List<Workout> workouts;
  const _Body({required this.summary, required this.workouts});

  @override
  Widget build(BuildContext context) {
    final s = summary;
    final prs = s.recentPrs(now: DateTime.now());
    final weeks = s.weeklyVolume.entries.toList();
    final lastWeeks = weeks
        .skip(weeks.length > 6 ? weeks.length - 6 : 0)
        .toList();
    final sessions = workouts
        .where(
          (w) =>
              !w.isCardio &&
              w.exercises.any((e) => StrengthStats.setsOf(e).isNotEmpty),
        )
        .toList()
        .reversed
        .take(8)
        .toList();

    return ListView(
      padding: EdgeInsets.only(
        top: Space.s8,
        bottom: MediaQuery.paddingOf(context).bottom + Space.s24,
      ),
      children: [
        InsetGroup(
          children: [
            Padding(
              padding: const EdgeInsets.all(Space.s16),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: [
                  _Stat('${s.workoutCount}', 'workouts'),
                  _Stat('${s.exercises.length}', 'exercises'),
                  _Stat('${prs.length}', 'PRs · 14 days'),
                ],
              ),
            ),
          ],
        ),
        if (prs.isNotEmpty) ...[
          const GroupHeader('Recent PRs'),
          InsetGroup(
            separatorIndent: IconTile.separatorIndent,
            children: [
              for (final pr in prs.take(6))
                GroupRow(
                  leading: const IconTile(
                    Icons.emoji_events_outlined,
                    TileColors.yellow,
                  ),
                  title: pr.exercise,
                  subtitle: pr.session.date,
                  trailing: Text(
                    pr.session.topSet.label,
                    style: AppTheme.text.label,
                  ),
                ),
            ],
          ),
        ],
        if (s.stalled.isNotEmpty) ...[
          const GroupHeader('Stalled (no PR in 3 sessions)'),
          InsetGroup(
            separatorIndent: IconTile.separatorIndent,
            children: [
              for (final e in s.stalled.take(5))
                GroupRow(
                  leading: const IconTile(
                    Icons.pause_circle_outline_rounded,
                    TileColors.orange,
                  ),
                  title: e.name,
                  subtitle: 'Best ${e.bestSet.label}',
                  chevron: true,
                  onTap: () => _openExercise(context, e),
                ),
            ],
          ),
        ],
        const GroupHeader('Exercises'),
        InsetGroup(
          children: [
            for (final e in s.exercises)
              GroupRow(
                title: e.name,
                subtitle: [
                  'Best ${e.bestSet.label}',
                  if (!e.isBodyweight) 'e1RM ${_kg(e.bestE1rm)} kg',
                  '${e.sessions.length} sessions',
                ].join(' · '),
                trailing: e.recentChange == null
                    ? null
                    : Text(
                        _pct(e.recentChange!),
                        style: AppTheme.text.label.copyWith(
                          color: AppTheme.readable(
                            e.recentChange! >= 0
                                ? AppTheme.success
                                : AppTheme.error,
                          ),
                        ),
                      ),
                chevron: true,
                onTap: () => _openExercise(context, e),
              ),
          ],
        ),
        if (lastWeeks.length > 1) ...[
          const GroupHeader('Weekly volume'),
          InsetGroup(
            children: [
              for (final w in lastWeeks)
                GroupRow(
                  title: 'Week of ${w.key}',
                  trailing: Text('${w.value} kg', style: AppTheme.text.label),
                ),
            ],
          ),
        ],
        if (sessions.isNotEmpty) ...[
          const GroupHeader('Analyse a session'),
          InsetGroup(
            separatorIndent: IconTile.separatorIndent,
            children: [
              for (final w in sessions)
                GroupRow(
                  leading: const IconTile(
                    Icons.fitness_center_rounded,
                    TileColors.teal,
                  ),
                  title: w.name,
                  subtitle: '${w.dateString} · ${w.exercises.length} exercises',
                  chevron: true,
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => _SessionScreen(workout: w, summary: s),
                    ),
                  ),
                ),
            ],
          ),
        ],
        const GroupHeader('Coach'),
        AiAnalysisSection(
          buttonLabel: 'Analyse my training',
          run: () => WorkoutAiService.analyzeHistory(s),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(
            Space.page + Space.s4,
            Space.s12,
            Space.page,
            0,
          ),
          child: Text(
            'e1RM is an Epley estimate from your best set; rough above 10 reps.',
            style: AppTheme.text.caption,
          ),
        ),
      ],
    );
  }

  void _openExercise(BuildContext context, ExerciseTrend e) => Navigator.push(
    context,
    MaterialPageRoute(builder: (_) => _ExerciseScreen(trend: e)),
  );
}

class _Stat extends StatelessWidget {
  final String value, label;
  const _Stat(this.value, this.label);
  @override
  Widget build(BuildContext context) => Column(
    children: [
      Text(
        value,
        style: AppTheme.text.subheading.copyWith(
          fontFeatures: const [FontFeature.tabularFigures()],
        ),
      ),
      const SizedBox(height: Space.s2),
      Text(label, style: AppTheme.text.caption),
    ],
  );
}

class _ExerciseScreen extends StatelessWidget {
  final ExerciseTrend trend;
  const _ExerciseScreen({required this.trend});

  @override
  Widget build(BuildContext context) {
    final e = trend;
    return Scaffold(
      backgroundColor: AppTheme.background,
      appBar: AppBar(title: Text(e.name, overflow: TextOverflow.ellipsis)),
      body: ListView(
        padding: EdgeInsets.only(
          top: Space.s8,
          bottom: MediaQuery.paddingOf(context).bottom + Space.s24,
        ),
        children: [
          InsetGroup(
            children: [
              Padding(
                padding: const EdgeInsets.all(Space.s16),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: [
                    _Stat(e.bestSet.label, 'best set'),
                    if (!e.isBodyweight)
                      _Stat('${_kg(e.bestE1rm)} kg', 'est. 1RM'),
                    if (e.recentChange != null)
                      _Stat(_pct(e.recentChange!), 'recent'),
                  ],
                ),
              ),
            ],
          ),
          const GroupHeader('Sessions'),
          InsetGroup(
            separatorIndent: IconTile.separatorIndent,
            children: [
              for (final s in e.sessions.reversed)
                GroupRow(
                  leading: s.isPr && s != e.sessions.first
                      ? const IconTile(
                          Icons.emoji_events_outlined,
                          TileColors.yellow,
                        )
                      : const IconTile(Icons.circle_outlined, TileColors.gray),
                  title: s.date,
                  subtitle: s.sets.map((x) => x.label).join(', '),
                  trailing: e.isBodyweight
                      ? null
                      : Text(
                          '${_kg(s.bestE1rm)} kg',
                          style: AppTheme.text.label,
                        ),
                ),
            ],
          ),
          const GroupHeader('Coach'),
          AiAnalysisSection(
            buttonLabel: 'Analyse ${e.name}',
            run: () => WorkoutAiService.analyzeExercise(e),
          ),
        ],
      ),
    );
  }
}

class _SessionScreen extends StatelessWidget {
  final Workout workout;
  final StrengthSummary summary;
  const _SessionScreen({required this.workout, required this.summary});

  @override
  Widget build(BuildContext context) {
    final w = workout;
    return Scaffold(
      backgroundColor: AppTheme.background,
      appBar: AppBar(title: Text(w.name, overflow: TextOverflow.ellipsis)),
      body: ListView(
        padding: EdgeInsets.only(
          top: Space.s8,
          bottom: MediaQuery.paddingOf(context).bottom + Space.s24,
        ),
        children: [
          GroupHeader('${w.dateString} · ${w.durationMinutes} min'),
          InsetGroup(
            children: [
              for (final ex in w.exercises)
                if (StrengthStats.setsOf(ex).isNotEmpty)
                  GroupRow(
                    title: ex.name,
                    subtitle: StrengthStats.setsOf(
                      ex,
                    ).map((x) => x.label).join(', '),
                  ),
            ],
          ),
          const GroupHeader('Coach'),
          AiAnalysisSection(
            buttonLabel: 'Analyse this session',
            run: () => WorkoutAiService.analyzeSession(w, summary),
          ),
        ],
      ),
    );
  }
}
