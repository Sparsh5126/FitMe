import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:fitme/core/ai/ai_key_screen.dart';
import 'package:fitme/core/ai/ai_key_service.dart';
import 'package:fitme/core/theme/app_theme.dart';
import 'package:fitme/core/widgets/grouped.dart';
import 'package:fitme/features/workout/models/workout_plan.dart';
import 'package:fitme/features/workout/providers/coach_providers.dart';
import 'package:fitme/features/workout/services/workout_ai_service.dart';
import 'package:fitme/features/workout/widgets/coach_widgets.dart';

/// Saved plans, plus the way in to a new one.
class AiPlansScreen extends ConsumerWidget {
  const AiPlansScreen({super.key});

  static Future<void> open(BuildContext context) => Navigator.push(
    context,
    MaterialPageRoute(builder: (_) => const AiPlansScreen()),
  );

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final plans = ref.watch(savedPlansProvider).value ?? const [];
    return Scaffold(
      backgroundColor: AppTheme.background,
      appBar: AppBar(title: const Text('Workout Plans')),
      body: ListView(
        padding: EdgeInsets.only(
          bottom: MediaQuery.paddingOf(context).bottom + Space.s24,
        ),
        children: [
          const SizedBox(height: Space.s8),
          InsetGroup(
            children: [
              GroupRow(
                leading: const IconTile(
                  Icons.auto_awesome_outlined,
                  TileColors.purple,
                ),
                title: 'New AI plan',
                subtitle: 'Built from your goal, schedule and equipment',
                chevron: true,
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => const AiPlanBuilderScreen(),
                  ),
                ),
              ),
            ],
          ),
          if (plans.isNotEmpty) ...[
            const GroupHeader('Saved'),
            InsetGroup(
              separatorIndent: IconTile.separatorIndent,
              children: [
                for (final p in plans)
                  Dismissible(
                    key: ValueKey(p.id),
                    direction: DismissDirection.endToStart,
                    background: Container(
                      color: AppTheme.error,
                      alignment: Alignment.centerRight,
                      padding: const EdgeInsets.only(right: Space.s20),
                      child: const Icon(
                        Icons.delete_outline_rounded,
                        color: Colors.white,
                      ),
                    ),
                    onDismissed: (_) => PlanStore.delete(p.id),
                    child: GroupRow(
                      leading: const IconTile(
                        Icons.event_note_outlined,
                        TileColors.indigo,
                      ),
                      title: p.title,
                      subtitle:
                          '${p.days.length} days · ${p.request.goal} · ${p.request.level}',
                      chevron: true,
                      onTap: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) =>
                              PlanDetailScreen(plan: p, saved: true),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(
                Space.page + Space.s4,
                Space.s8,
                Space.page,
                0,
              ),
              child: Text(
                'Swipe left on a plan to delete it.',
                style: AppTheme.text.caption,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class AiPlanBuilderScreen extends ConsumerStatefulWidget {
  const AiPlanBuilderScreen({super.key});

  @override
  ConsumerState<AiPlanBuilderScreen> createState() =>
      _AiPlanBuilderScreenState();
}

class _AiPlanBuilderScreenState extends ConsumerState<AiPlanBuilderScreen> {
  static const _goals = [
    'Strength',
    'Muscle gain',
    'Fat loss',
    'General fitness',
  ];
  static const _days = ['2', '3', '4', '5', '6'];
  static const _lengths = ['30 min', '45 min', '60 min', '90 min'];
  static const _levels = ['Beginner', 'Intermediate', 'Advanced'];
  static const _equipment = ['Full gym', 'Dumbbells only', 'Home, bodyweight'];

  String _goal = 'Muscle gain', _daysPerWeek = '4', _length = '60 min';
  String _level = 'Beginner', _gear = 'Full gym';
  final _notes = TextEditingController();
  bool _loading = false;
  String? _error;

  @override
  void dispose() {
    _notes.dispose();
    super.dispose();
  }

  Future<void> _generate() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final plan = await WorkoutAiService.generatePlan(
        PlanRequest(
          goal: _goal,
          daysPerWeek: int.parse(_daysPerWeek),
          minutes: int.parse(_length.split(' ').first),
          level: _level,
          equipment: _gear,
          notes: _notes.text.trim(),
        ),
      );
      if (!mounted) return;
      await Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => PlanDetailScreen(plan: plan, saved: false),
        ),
      );
    } catch (e) {
      if (mounted) setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final hasKey = ref.watch(hasAiKeyProvider);
    return Scaffold(
      backgroundColor: AppTheme.background,
      appBar: AppBar(title: const Text('New AI Plan')),
      body: !hasKey
          ? const AiKeyRequiredView(feature: 'AI workout plans')
          : ListView(
              padding: EdgeInsets.only(
                top: Space.s8,
                bottom: MediaQuery.paddingOf(context).bottom + Space.s24,
              ),
              children: [
                const GroupHeader('Goal'),
                ChoiceChips(
                  options: _goals,
                  selected: _goal,
                  onSelect: (v) => setState(() => _goal = v),
                ),
                const GroupHeader('Days per week'),
                ChoiceChips(
                  options: _days,
                  selected: _daysPerWeek,
                  onSelect: (v) => setState(() => _daysPerWeek = v),
                ),
                const GroupHeader('Session length'),
                ChoiceChips(
                  options: _lengths,
                  selected: _length,
                  onSelect: (v) => setState(() => _length = v),
                ),
                const GroupHeader('Experience'),
                ChoiceChips(
                  options: _levels,
                  selected: _level,
                  onSelect: (v) => setState(() => _level = v),
                ),
                const GroupHeader('Equipment'),
                ChoiceChips(
                  options: _equipment,
                  selected: _gear,
                  onSelect: (v) => setState(() => _gear = v),
                ),
                const GroupHeader('Anything else (optional)'),
                InsetGroup(
                  children: [
                    Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: Space.s16,
                        vertical: Space.s4,
                      ),
                      child: TextField(
                        controller: _notes,
                        maxLines: 3,
                        minLines: 1,
                        maxLength: 200,
                        textCapitalization: TextCapitalization.sentences,
                        decoration: const InputDecoration(
                          border: InputBorder.none,
                          counterText: '',
                          hintText:
                              'e.g. weak shoulders, want bigger arms, no deadlifts',
                        ),
                      ),
                    ),
                  ],
                ),
                if (_error != null)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(
                      Space.page + Space.s4,
                      Space.s12,
                      Space.page,
                      0,
                    ),
                    child: Text(
                      _error!,
                      style: AppTheme.text.label.copyWith(
                        color: AppTheme.error,
                      ),
                    ),
                  ),
                const SizedBox(height: Space.s24),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: Space.page),
                  child: PrimaryButton(
                    label: _loading ? 'Building your plan…' : 'Generate Plan',
                    icon: Icons.auto_awesome_outlined,
                    loading: _loading,
                    onPressed: _loading ? null : _generate,
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(
                    Space.page + Space.s4,
                    Space.s12,
                    Space.page,
                    0,
                  ),
                  child: Text(
                    'Plans are AI-generated guidance, not medical advice. Stop any '
                    'exercise that causes pain.',
                    style: AppTheme.text.caption,
                  ),
                ),
              ],
            ),
    );
  }
}

class PlanDetailScreen extends StatefulWidget {
  final WorkoutPlan plan;
  final bool saved;
  const PlanDetailScreen({super.key, required this.plan, required this.saved});

  @override
  State<PlanDetailScreen> createState() => _PlanDetailScreenState();
}

class _PlanDetailScreenState extends State<PlanDetailScreen> {
  late bool _saved = widget.saved;

  static String _rest(int s) =>
      s >= 60 && s % 60 == 0 ? '${s ~/ 60} min' : '$s s';

  @override
  Widget build(BuildContext context) {
    final p = widget.plan;
    return Scaffold(
      backgroundColor: AppTheme.background,
      appBar: AppBar(
        title: Text(p.title, overflow: TextOverflow.ellipsis),
        actions: [
          if (!_saved)
            TextButton(
              onPressed: () async {
                await PlanStore.save(p);
                if (!context.mounted) return;
                setState(() => _saved = true);
                ScaffoldMessenger.of(
                  context,
                ).showSnackBar(const SnackBar(content: Text('Plan saved')));
              },
              child: const Text('Save'),
            ),
        ],
      ),
      body: ListView(
        padding: EdgeInsets.only(
          top: Space.s8,
          bottom: MediaQuery.paddingOf(context).bottom + Space.s24,
        ),
        children: [
          if (p.overview.isNotEmpty)
            InsetGroup(
              children: [
                Padding(
                  padding: const EdgeInsets.all(Space.s16),
                  child: Text(
                    p.overview,
                    style: AppTheme.text.body.copyWith(height: 1.4),
                  ),
                ),
              ],
            ),
          for (final day in p.days) ...[
            GroupHeader(
              day.focus.isEmpty ? day.name : '${day.name} · ${day.focus}',
            ),
            InsetGroup(
              children: [
                for (final ex in day.exercises)
                  GroupRow(
                    title: ex.name,
                    subtitle: [
                      '${ex.sets} × ${ex.reps}',
                      'rest ${_rest(ex.restSeconds)}',
                      if (ex.notes.isNotEmpty) ex.notes,
                    ].join(' · '),
                  ),
              ],
            ),
          ],
          if (p.progression.isNotEmpty) ...[
            const GroupHeader('How to progress'),
            InsetGroup(
              children: [
                Padding(
                  padding: const EdgeInsets.all(Space.s16),
                  child: Text(
                    p.progression,
                    style: AppTheme.text.body.copyWith(height: 1.4),
                  ),
                ),
              ],
            ),
          ],
          Padding(
            padding: const EdgeInsets.fromLTRB(
              Space.page + Space.s4,
              Space.s12,
              Space.page,
              0,
            ),
            child: Text(
              'AI-generated guidance, not medical advice. Stop any exercise that causes pain.',
              style: AppTheme.text.caption,
            ),
          ),
        ],
      ),
    );
  }
}
