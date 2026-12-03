import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:fitme/core/models/workout.dart';
import 'package:fitme/features/dashboard/providers/user_provider.dart';
import 'package:fitme/features/workout/data/exercise_catalog.dart';
import 'package:fitme/features/workout/providers/workout_log_provider.dart';
import 'package:fitme/features/workout/services/calorie_estimator.dart';
import 'package:fitme/core/theme/app_theme.dart';
import 'package:fitme/core/widgets/grouped.dart';

/// Quick workout log. Defaults (Strength · Standard · 45 min) are pre-selected,
/// so a typical session is one tap on "Log". Muscles and exercise count are
/// optional extras. Pass [existing] to edit a logged session.
class QuickWorkoutSheet extends ConsumerStatefulWidget {
  final Workout? existing;
  const QuickWorkoutSheet({super.key, this.existing});

  static Future<void> show(BuildContext context, {Workout? existing}) {
    return showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => QuickWorkoutSheet(existing: existing),
    );
  }

  @override
  ConsumerState<QuickWorkoutSheet> createState() => _QuickWorkoutSheetState();
}

class _QuickWorkoutSheetState extends ConsumerState<QuickWorkoutSheet> {
  static const _durations = [15, 30, 45, 60, 90];

  late WorkoutKind _kind;
  late WorkoutIntensity _intensity;
  late int _minutes;
  late Set<String> _muscles;
  late int _exerciseCount;
  bool _saving = false;

  bool get _editing => widget.existing != null;

  @override
  void initState() {
    super.initState();
    final w = widget.existing;
    _kind = w?.kind ?? WorkoutKind.strength;
    _intensity = w?.intensity ?? WorkoutIntensity.standard;
    _minutes = w?.durationMinutes ?? 45;
    _muscles = {...?w?.muscles};
    _exerciseCount = w?.exerciseCount ?? 0;
  }

  Future<void> _save() async {
    if (_saving) return;
    setState(() => _saving = true);
    HapticFeedback.mediumImpact();
    final log = ref.read(workoutLogProvider);
    final muscles = _kind == WorkoutKind.strength
        ? _muscles.toList()
        : <String>[];
    final count = _kind == WorkoutKind.strength && _exerciseCount > 0
        ? _exerciseCount
        : null;
    if (_editing) {
      await log.update(
        widget.existing!.copyWith(
          kind: _kind,
          intensity: _intensity,
          loggedMinutes: _minutes,
          muscles: muscles,
          exerciseCount: count,
        ),
      );
    } else {
      await log.quickLog(
        kind: _kind,
        intensity: _intensity,
        minutes: _minutes,
        muscles: muscles,
        exerciseCount: count,
      );
    }
    if (mounted) Navigator.pop(context);
  }

  Future<void> _delete() async {
    await ref.read(workoutLogProvider).delete(widget.existing!.id);
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final weight = ref.watch(userProfileProvider).value?.weight ?? 70;
    final kcal = CalorieEstimator.estimate(
      kind: _kind,
      intensity: _intensity,
      minutes: _minutes,
      weightKg: weight,
    );

    return Container(
      decoration: BoxDecoration(
        color: AppTheme.background,
        borderRadius: const BorderRadius.vertical(
          top: Radius.circular(Radii.xxl),
        ),
      ),
      padding: EdgeInsets.fromLTRB(
        Space.page,
        Space.s8,
        Space.page,
        Space.s16 + MediaQuery.of(context).viewInsets.bottom,
      ),
      child: SafeArea(
        top: false,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const _DragHandle(),
              const SizedBox(height: Space.s16),
              Text(
                _editing ? 'Edit workout' : 'Log workout',
                style: AppTheme.text.heading,
              ),
              const SizedBox(height: Space.s16),
              _Segmented<WorkoutKind>(
                values: WorkoutKind.values,
                selected: _kind,
                label: (k) => k.label,
                onChanged: (k) => setState(() => _kind = k),
              ),
              const SizedBox(height: Space.s12),
              _Segmented<WorkoutIntensity>(
                values: WorkoutIntensity.values,
                selected: _intensity,
                label: (i) => i.label,
                onChanged: (i) => setState(() => _intensity = i),
              ),
              const _Label('Duration'),
              Wrap(
                spacing: Space.s8,
                runSpacing: Space.s8,
                children: [
                  for (final d in _durations)
                    _Chip(
                      text: d >= 60
                          ? '${d ~/ 60}h${d % 60 == 0 ? '' : ' ${d % 60}m'}'
                          : '$d min',
                      selected: _minutes == d,
                      onTap: () => setState(() => _minutes = d),
                    ),
                  _Chip(
                    text: _durations.contains(_minutes)
                        ? 'Other'
                        : '$_minutes min',
                    selected: !_durations.contains(_minutes),
                    onTap: _pickCustomMinutes,
                  ),
                ],
              ),
              if (_kind == WorkoutKind.strength) ...[
                const _Label('Muscles (optional)'),
                Wrap(
                  spacing: Space.s8,
                  runSpacing: Space.s8,
                  children: [
                    for (final m in kMuscleGroups)
                      _Chip(
                        text: m,
                        selected: _muscles.contains(m),
                        onTap: () => setState(
                          () => _muscles.contains(m)
                              ? _muscles.remove(m)
                              : _muscles.add(m),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: Space.s24),
                InsetGroup(
                  inset: false,
                  children: [
                    GroupRow(
                      title: 'Exercises',
                      subtitle: 'Optional',
                      trailing: _Stepper(
                        value: _exerciseCount,
                        onChanged: (v) => setState(() => _exerciseCount = v),
                      ),
                    ),
                  ],
                ),
              ],
              const SizedBox(height: Space.s16),
              Text(
                '≈ $kcal kcal burned (estimate)',
                style: AppTheme.text.bodySecondary.copyWith(
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
              const SizedBox(height: Space.s12),
              Row(
                children: [
                  if (_editing)
                    IconButton(
                      onPressed: _saving ? null : _delete,
                      icon: Icon(
                        Icons.delete_outline_rounded,
                        color: AppTheme.error,
                      ),
                      tooltip: 'Delete',
                    ),
                  Expanded(
                    child: PrimaryButton(
                      label: _editing ? 'Save' : 'Log',
                      onPressed: _saving ? null : _save,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _pickCustomMinutes() async {
    final ctrl = TextEditingController(text: '$_minutes');
    final value = await showDialog<int>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Minutes'),
        content: TextField(
          controller: ctrl,
          autofocus: true,
          keyboardType: TextInputType.number,
          inputFormatters: [FilteringTextInputFormatter.digitsOnly],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, int.tryParse(ctrl.text)),
            child: const Text('OK'),
          ),
        ],
      ),
    );
    if (value != null && value > 0 && value <= 600) {
      setState(() => _minutes = value);
    }
  }
}

class _DragHandle extends StatelessWidget {
  const _DragHandle();

  @override
  Widget build(BuildContext context) => Center(
    child: Container(
      width: 36,
      height: 5,
      decoration: BoxDecoration(
        color: AppTheme.textDisabled,
        borderRadius: BorderRadius.circular(Radii.pill),
      ),
    ),
  );
}

/// Small uppercase label above a group of controls inside the sheet.
class _Label extends StatelessWidget {
  final String text;
  const _Label(this.text);

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(
      Space.s16,
      Space.s24,
      Space.s16,
      Space.s8,
    ),
    child: Text(text.toUpperCase(), style: AppTheme.text.overline),
  );
}

/// Neutral segmented control: gray track, raised surface thumb, ink text.
class _Segmented<T> extends StatelessWidget {
  final List<T> values;
  final T selected;
  final String Function(T) label;
  final ValueChanged<T> onChanged;

  const _Segmented({
    required this.values,
    required this.selected,
    required this.label,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final thumb = AppTheme.isLight
        ? AppTheme.surface
        : AppTheme.surfaceElevated;
    return Container(
      padding: const EdgeInsets.all(Space.s2),
      decoration: BoxDecoration(
        color: AppTheme.surfaceSecondary,
        borderRadius: BorderRadius.circular(Radii.sm + Space.s2),
      ),
      child: Row(
        children: [
          for (final v in values)
            Expanded(
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () {
                  HapticFeedback.selectionClick();
                  onChanged(v);
                },
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 150),
                  padding: const EdgeInsets.symmetric(vertical: Space.s8),
                  decoration: BoxDecoration(
                    color: v == selected ? thumb : Colors.transparent,
                    borderRadius: BorderRadius.circular(Radii.sm),
                    boxShadow: v == selected
                        ? [
                            BoxShadow(
                              color: FixedColors.shadow.withValues(alpha: 0.08),
                              blurRadius: 4,
                              offset: const Offset(0, 1),
                            ),
                          ]
                        : null,
                  ),
                  alignment: Alignment.center,
                  child: Text(
                    label(v),
                    style: AppTheme.text.label.copyWith(
                      color: v == selected
                          ? AppTheme.textPrimary
                          : AppTheme.textSecondary,
                      fontWeight: v == selected
                          ? FontWeights.semibold
                          : FontWeights.medium,
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Choice chip: surface when off, neutral ink fill when on.
class _Chip extends StatelessWidget {
  final String text;
  final bool selected;
  final VoidCallback onTap;
  const _Chip({
    required this.text,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () {
        HapticFeedback.selectionClick();
        onTap();
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        padding: const EdgeInsets.symmetric(
          horizontal: Space.s16,
          vertical: Space.s8,
        ),
        decoration: BoxDecoration(
          color: selected ? AppTheme.textPrimary : AppTheme.surface,
          borderRadius: BorderRadius.circular(Radii.pill),
        ),
        child: Text(
          text,
          style: AppTheme.text.label.copyWith(
            color: selected ? AppTheme.background : AppTheme.textPrimary,
            fontWeight: FontWeights.semibold,
          ),
        ),
      ),
    );
  }
}

class _Stepper extends StatelessWidget {
  final int value;
  final ValueChanged<int> onChanged;
  const _Stepper({required this.value, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        IconButton(
          visualDensity: VisualDensity.compact,
          onPressed: value > 0 ? () => onChanged(value - 1) : null,
          icon: Icon(
            Icons.remove_circle_outline_rounded,
            color: AppTheme.textSecondary,
          ),
        ),
        SizedBox(
          width: 24,
          child: Text(
            value == 0 ? '–' : '$value',
            textAlign: TextAlign.center,
            style: AppTheme.text.body.copyWith(
              fontWeight: FontWeights.semibold,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ),
        IconButton(
          visualDensity: VisualDensity.compact,
          onPressed: value < 20 ? () => onChanged(value + 1) : null,
          icon: Icon(
            Icons.add_circle_outline_rounded,
            color: AppTheme.textPrimary,
          ),
        ),
      ],
    );
  }
}
