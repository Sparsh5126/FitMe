import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:fitme/features/workout/data/exercise_catalog.dart';
import 'package:fitme/features/workout/providers/workout_log_provider.dart';
import 'package:fitme/core/theme/app_theme.dart';
import 'package:fitme/core/widgets/grouped.dart';

/// Log one exercise with its working sets (or minutes, for cardio).
/// Starts with 3 sets pre-filled from the exercise's PR, so a repeat exercise
/// is a single tap on "Log".
class AddExerciseSheet extends ConsumerStatefulWidget {
  final CatalogExercise exercise;
  const AddExerciseSheet({super.key, required this.exercise});

  static Future<void> show(BuildContext context, CatalogExercise exercise) {
    return showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => AddExerciseSheet(exercise: exercise),
    );
  }

  @override
  ConsumerState<AddExerciseSheet> createState() => _AddExerciseSheetState();
}

class _SetRow {
  final TextEditingController reps;
  final TextEditingController weight;
  _SetRow(int r, double w)
    : reps = TextEditingController(text: '$r'),
      weight = TextEditingController(text: w == 0 ? '' : _fmt(w));

  static String _fmt(double w) =>
      w == w.roundToDouble() ? '${w.toInt()}' : w.toStringAsFixed(1);

  void dispose() {
    reps.dispose();
    weight.dispose();
  }
}

class _AddExerciseSheetState extends ConsumerState<AddExerciseSheet> {
  final List<_SetRow> _rows = [];
  final _minutes = TextEditingController(text: '30');
  bool _saving = false;
  bool _seeded = false;

  @override
  void dispose() {
    for (final r in _rows) {
      r.dispose();
    }
    _minutes.dispose();
    super.dispose();
  }

  void _seed() {
    if (_seeded) return;
    _seeded = true;
    final library = ref.read(exerciseLibraryProvider).value ?? const [];
    final known = library.where((e) => e.id == widget.exercise.id).firstOrNull;
    final reps = known?.prReps ?? 10;
    final weight = known?.prWeight ?? 0;
    for (var i = 0; i < 3; i++) {
      _rows.add(_SetRow(reps, weight));
    }
  }

  void _addSet() {
    final last = _rows.isNotEmpty ? _rows.last : null;
    setState(() {
      _rows.add(
        _SetRow(
          int.tryParse(last?.reps.text ?? '') ?? 10,
          double.tryParse(last?.weight.text ?? '') ?? 0,
        ),
      );
    });
  }

  Future<void> _save() async {
    if (_saving) return;
    final sets = _rows
        .map(
          (r) => LoggedSet(
            int.tryParse(r.reps.text) ?? 0,
            double.tryParse(r.weight.text) ?? 0,
          ),
        )
        .where((s) => s.reps > 0)
        .toList();
    if (!widget.exercise.isCardio && sets.isEmpty) return;
    setState(() => _saving = true);
    HapticFeedback.mediumImpact();
    await ref
        .read(workoutLogProvider)
        .addExercise(
          exercise: widget.exercise,
          sets: sets,
          cardioMinutes: int.tryParse(_minutes.text),
        );
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    _seed();
    final ex = widget.exercise;
    final library = ref.watch(exerciseLibraryProvider).value ?? const [];
    final known = library.where((e) => e.id == ex.id).firstOrNull;
    final linkColor = AppTheme.isLight ? AppTheme.accentDark : AppTheme.accent;
    final numberStyle = AppTheme.text.body.copyWith(
      fontFeatures: const [FontFeature.tabularFigures()],
    );

    InputDecoration box(String hint) => InputDecoration(
      hintText: hint,
      hintStyle: AppTheme.text.body.copyWith(color: AppTheme.textDisabled),
      isDense: true,
      filled: true,
      fillColor: AppTheme.surfaceSecondary,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(Radii.sm),
        borderSide: BorderSide.none,
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(Radii.sm),
        borderSide: BorderSide(color: AppTheme.accent, width: 1.5),
      ),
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
              Center(
                child: Container(
                  width: 36,
                  height: 5,
                  decoration: BoxDecoration(
                    color: AppTheme.textDisabled,
                    borderRadius: BorderRadius.circular(Radii.pill),
                  ),
                ),
              ),
              const SizedBox(height: Space.s16),
              Text(ex.name, style: AppTheme.text.heading),
              const SizedBox(height: Space.s4),
              Text(
                known?.prWeight != null || known?.prReps != null
                    ? '${ex.muscle} · PR ${known?.prWeight?.toStringAsFixed(1) ?? '–'} kg × ${known?.prReps ?? '–'}'
                    : ex.muscle,
                style: AppTheme.text.bodySecondary,
              ),
              const SizedBox(height: Space.s24),
              if (ex.isCardio)
                InsetGroup(
                  inset: false,
                  children: [
                    Padding(
                      padding: const EdgeInsets.all(Space.s12),
                      child: TextField(
                        controller: _minutes,
                        keyboardType: TextInputType.number,
                        inputFormatters: [
                          FilteringTextInputFormatter.digitsOnly,
                        ],
                        style: numberStyle,
                        decoration: box('Minutes').copyWith(suffixText: 'min'),
                      ),
                    ),
                  ],
                )
              else
                InsetGroup(
                  inset: false,
                  children: [
                    for (var i = 0; i < _rows.length; i++)
                      Padding(
                        padding: const EdgeInsets.fromLTRB(
                          Space.s16,
                          Space.s8,
                          Space.s4,
                          Space.s8,
                        ),
                        child: Row(
                          children: [
                            SizedBox(
                              width: 48,
                              child: Text(
                                'Set ${i + 1}',
                                style: AppTheme.text.label,
                              ),
                            ),
                            Expanded(
                              child: TextField(
                                controller: _rows[i].weight,
                                keyboardType:
                                    const TextInputType.numberWithOptions(
                                      decimal: true,
                                    ),
                                style: numberStyle,
                                decoration: box(
                                  ex.isBodyweight ? 'BW' : 'kg',
                                ).copyWith(suffixText: 'kg'),
                              ),
                            ),
                            const SizedBox(width: Space.s8),
                            Expanded(
                              child: TextField(
                                controller: _rows[i].reps,
                                keyboardType: TextInputType.number,
                                inputFormatters: [
                                  FilteringTextInputFormatter.digitsOnly,
                                ],
                                style: numberStyle,
                                decoration: box(
                                  'reps',
                                ).copyWith(suffixText: 'reps'),
                              ),
                            ),
                            IconButton(
                              onPressed: _rows.length > 1
                                  ? () => setState(
                                      () => _rows.removeAt(i).dispose(),
                                    )
                                  : null,
                              icon: Icon(
                                Icons.close_rounded,
                                color: AppTheme.textSecondary,
                                size: 18,
                              ),
                            ),
                          ],
                        ),
                      ),
                    InkWell(
                      onTap: _addSet,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: Space.s16,
                          vertical: Space.s12,
                        ),
                        child: Row(
                          children: [
                            Icon(Icons.add_rounded, color: linkColor, size: 20),
                            const SizedBox(width: Space.s8),
                            Text(
                              'Add set',
                              style: AppTheme.text.body.copyWith(
                                color: linkColor,
                                fontWeight: FontWeights.medium,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              const SizedBox(height: Space.s24),
              PrimaryButton(label: 'Log', onPressed: _saving ? null : _save),
            ],
          ),
        ),
      ),
    );
  }
}
