import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:fitme/features/workout/data/exercise_catalog.dart';
import 'package:fitme/features/workout/providers/workout_log_provider.dart';
import 'package:fitme/features/workout/widgets/add_exercise_sheet.dart';
import 'package:fitme/core/theme/app_theme.dart';
import 'package:fitme/core/widgets/grouped.dart';

/// Exercise search for the Search tab. Exercises you've logged before (with
/// PRs) come first; tapping one opens the sets/reps sheet.
class ExerciseSearchPanel extends ConsumerStatefulWidget {
  const ExerciseSearchPanel({super.key});

  @override
  ConsumerState<ExerciseSearchPanel> createState() =>
      _ExerciseSearchPanelState();
}

class _ExerciseSearchPanelState extends ConsumerState<ExerciseSearchPanel> {
  final _controller = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final library = ref.watch(exerciseLibraryProvider).value ?? const [];
    final prById = {for (final e in library) e.id: e};

    final results = searchCatalog(_query).toList()
      ..sort((a, b) {
        final ka = prById.containsKey(a.id) ? 0 : 1;
        final kb = prById.containsKey(b.id) ? 0 : 1;
        return ka != kb ? ka - kb : 0;
      });

    // Let the user log something that isn't in the catalog.
    final custom =
        _query.trim().isNotEmpty &&
            !results.any(
              (e) => e.name.toLowerCase() == _query.trim().toLowerCase(),
            )
        ? CatalogExercise(_capitalise(_query.trim()), 'Other')
        : null;

    final linkColor = AppTheme.isLight ? AppTheme.accentDark : AppTheme.accent;

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: Space.page),
          child: TextField(
            controller: _controller,
            autofocus: true,
            onChanged: (v) => setState(() => _query = v),
            style: AppTheme.text.body,
            decoration: InputDecoration(
              hintText: 'Search exercise…',
              hintStyle: AppTheme.text.body.copyWith(
                color: AppTheme.textDisabled,
              ),
              prefixIcon: Icon(
                Icons.search_rounded,
                color: AppTheme.textSecondary,
              ),
              filled: true,
              fillColor: AppTheme.surface,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(Radii.md),
                borderSide: BorderSide.none,
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(Radii.md),
                borderSide: BorderSide(color: AppTheme.accent, width: 1.5),
              ),
            ),
          ),
        ),
        Expanded(
          child: ListView(
            padding: EdgeInsets.only(top: Space.s16, bottom: Space.s24),
            children: [
              if (custom != null || results.isNotEmpty)
                InsetGroup(
                  separatorIndent: Space.s16 + 24 + Space.s12,
                  children: [
                    if (custom != null)
                      GroupRow(
                        leading: Icon(Icons.add_rounded, color: linkColor),
                        title: 'Log "${custom.name}"',
                        onTap: () => AddExerciseSheet.show(context, custom),
                      ),
                    for (final ex in results)
                      GroupRow(
                        leading: Icon(
                          ex.isCardio
                              ? Icons.directions_run_rounded
                              : Icons.fitness_center_rounded,
                          color: AppTheme.textSecondary,
                        ),
                        title: ex.name,
                        subtitle: _subtitle(
                          ex,
                          prById[ex.id]?.prWeight,
                          prById[ex.id]?.prReps,
                        ),
                        trailing: Icon(
                          Icons.add_circle_outline_rounded,
                          color: linkColor,
                        ),
                        onTap: () => AddExerciseSheet.show(context, ex),
                      ),
                  ],
                ),
            ],
          ),
        ),
      ],
    );
  }

  static String _subtitle(CatalogExercise ex, double? prWeight, int? prReps) {
    if (prWeight == null && prReps == null) return ex.muscle;
    final w = prWeight != null && prWeight > 0
        ? '${prWeight == prWeight.roundToDouble() ? prWeight.toInt() : prWeight} kg × '
        : '';
    return '${ex.muscle} · PR $w${prReps ?? '-'}';
  }

  static String _capitalise(String s) =>
      s.isEmpty ? s : s[0].toUpperCase() + s.substring(1);
}
