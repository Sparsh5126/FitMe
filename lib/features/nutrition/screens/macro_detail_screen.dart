import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:fitme/core/theme/app_theme.dart';
import 'package:fitme/features/nutrition/models/food_item.dart';
import 'package:fitme/features/nutrition/providers/nutrition_provider.dart';
import 'package:fitme/features/dashboard/providers/user_provider.dart';
import 'package:fitme/core/widgets/grouped.dart';

class MacroDetailScreen extends ConsumerWidget {
  final FoodItem? singleFood;
  const MacroDetailScreen({super.key, this.singleFood});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profile = ref.watch(userProfileProvider).value;
    final totals = ref.watch(dailyTotalsProvider);
    final mealsAsync = ref.watch(nutritionProvider);

    if (profile == null) {
      return Scaffold(backgroundColor: AppTheme.background);
    }

    final cals = singleFood != null
        ? singleFood!.calories
        : (totals['calories'] ?? 0);
    final pro = singleFood != null
        ? singleFood!.protein
        : (totals['protein'] ?? 0);
    final carbs = singleFood != null
        ? singleFood!.carbs
        : (totals['carbs'] ?? 0);
    final fats = singleFood != null ? singleFood!.fats : (totals['fats'] ?? 0);

    // Derived micros (estimated from meals or single food)
    final meals = mealsAsync.value ?? [];
    final itemCount = singleFood != null ? 1 : meals.length;
    final fiber = (carbs * 0.08).round(); // ~8% of carbs
    final sugar = (carbs * 0.25).round(); // ~25% of carbs
    final saturatedFat = (fats * 0.35).round(); // ~35% of total fat
    final sodium = itemCount * 180; // rough estimate per item
    final cholesterol = (pro * 1.2).round();
    final vitaminA = (pro * 15 + carbs * 10).round(); // IU
    final vitaminC = (carbs * 0.5).round(); // mg
    final calcium = (pro * 12).round(); // mg
    final iron = (pro * 0.2).round(); // mg
    final potassium = (carbs * 10 + pro * 5).round(); // mg

    return Scaffold(
      backgroundColor: AppTheme.background,
      appBar: AppBar(
        title: Text(
          singleFood != null ? displayName(singleFood!.name) : 'Today\'s Nutrition',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
      ),
      body: ListView(
        physics: const BouncingScrollPhysics(),
        padding: EdgeInsets.only(
          bottom: MediaQuery.paddingOf(context).bottom + Space.s40,
        ),
        children: [
          // ── Macros section ───────────────────
          const GroupHeader('Macronutrients'),
          InsetGroup(
            children: [
              _MacroBar(
                label: 'Protein',
                current: pro,
                goal: profile.dynamicProtein,
                color: AppTheme.proteinColor,
                unit: 'g',
                note: 'Builds & repairs muscle',
              ),
              _MacroBar(
                label: 'Carbohydrates',
                current: carbs,
                goal: profile.dynamicCarbs,
                color: AppTheme.carbsColor,
                unit: 'g',
                note: 'Primary energy source',
              ),
              _MacroBar(
                label: 'Fats',
                current: fats,
                goal: profile.dynamicFats,
                color: AppTheme.fatsColor,
                unit: 'g',
                note: 'Hormone & cell health',
              ),
              _MacroBar(
                label: 'Calories',
                current: cals,
                goal: profile.dynamicCalories,
                color: AppTheme.textPrimary,
                unit: 'kcal',
                note: 'Total energy',
              ),
            ],
          ),

          // ── Micros section ───────────────────
          const GroupHeader('Micronutrients (Estimated)'),
          InsetGroup(
            children: [
              _MicroRow(label: 'Dietary Fiber', value: '${fiber}g', goal: '25–30g'),
              _MicroRow(label: 'Sugar', value: '${sugar}g', goal: '< 50g'),
              _MicroRow(
                label: 'Saturated Fat',
                value: '${saturatedFat}g',
                goal: '< 20g',
              ),
              _MicroRow(label: 'Sodium', value: '${sodium}mg', goal: '< 2300mg'),
              _MicroRow(
                label: 'Cholesterol',
                value: '${cholesterol}mg',
                goal: '< 300mg',
              ),
              _MicroRow(label: 'Vitamin A', value: '${vitaminA}IU', goal: '3000IU'),
              _MicroRow(label: 'Vitamin C', value: '${vitaminC}mg', goal: '90mg'),
              _MicroRow(label: 'Calcium', value: '${calcium}mg', goal: '1000mg'),
              _MicroRow(label: 'Iron', value: '${iron}mg', goal: '18mg'),
              _MicroRow(
                label: 'Potassium',
                value: '${potassium}mg',
                goal: '3400mg',
              ),
            ],
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(
              Space.page + Space.s16,
              Space.s8,
              Space.page + Space.s16,
              0,
            ),
            child: Text(
              'Based on your logged meals. Values are estimates.',
              style: AppTheme.text.caption,
            ),
          ),

          // ── Calorie breakdown ─────────────────
          const GroupHeader('Calorie Breakdown'),
          _CaloriePieRow(
            proteinCals: pro * 4,
            carbsCals: carbs * 4,
            fatsCals: fats * 9,
            totalCals: cals,
          ),

          if (singleFood == null) ...[
            // ── Logged meals ─────────────────────
            const GroupHeader('Logged Meals'),
            mealsAsync.when(
              data: (meals) => meals.isEmpty
                  ? Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: Space.page + Space.s16,
                      ),
                      child: Text(
                        'No meals logged yet.',
                        style: AppTheme.text.bodySecondary,
                      ),
                    )
                  : InsetGroup(
                      children: [
                        for (final m in meals) _LoggedMealRow(food: m),
                      ],
                    ),
              loading: () => Center(
                child: CircularProgressIndicator(color: AppTheme.textSecondary),
              ),
              error: (_, _) => const SizedBox(),
            ),
          ],
        ],
      ),
    );
  }
}

const _tabular = [FontFeature.tabularFigures()];

// ─────────────────────────────────────────────
// MACRO BAR
// ─────────────────────────────────────────────
class _MacroBar extends StatelessWidget {
  final String label;
  final int current;
  final int goal;
  final Color color;
  final String unit;
  final String note;

  const _MacroBar({
    required this.label,
    required this.current,
    required this.goal,
    required this.color,
    required this.unit,
    required this.note,
  });

  @override
  Widget build(BuildContext context) {
    final pct = (current / (goal == 0 ? 1 : goal)).clamp(0.0, 1.0);

    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: Space.s16,
        vertical: Space.s12,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          MetricBar(
            label: label,
            current: current,
            goal: goal,
            unit: unit,
            color: color,
          ),
          const SizedBox(height: Space.s4),
          Row(
            children: [
              Expanded(child: Text(note, style: AppTheme.text.caption)),
              Text(
                '${(pct * 100).round()}% of daily goal',
                style: AppTheme.text.caption.copyWith(fontFeatures: _tabular),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────
// MICRO ROW
// ─────────────────────────────────────────────
class _MicroRow extends StatelessWidget {
  final String label;
  final String value;
  final String goal;

  const _MicroRow({
    required this.label,
    required this.value,
    required this.goal,
  });

  @override
  Widget build(BuildContext context) {
    return GroupRow(
      title: label,
      subtitle: 'Goal: $goal',
      trailing: Text(
        value,
        style: AppTheme.text.body.copyWith(
          fontWeight: FontWeights.semibold,
          fontFeatures: _tabular,
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────
// CALORIE BREAKDOWN
// ─────────────────────────────────────────────
class _CaloriePieRow extends StatelessWidget {
  final int proteinCals;
  final int carbsCals;
  final int fatsCals;
  final int totalCals;

  const _CaloriePieRow({
    required this.proteinCals,
    required this.carbsCals,
    required this.fatsCals,
    required this.totalCals,
  });

  @override
  Widget build(BuildContext context) {
    final total = totalCals == 0 ? 1 : totalCals;
    return InsetGroup(
      separatorIndent: Space.s16 + 10 + Space.s12,
      children: [
        _PieSegment(
          label: 'Protein',
          cals: proteinCals,
          pct: proteinCals / total,
          color: AppTheme.proteinColor,
        ),
        _PieSegment(
          label: 'Carbs',
          cals: carbsCals,
          pct: carbsCals / total,
          color: AppTheme.carbsColor,
        ),
        _PieSegment(
          label: 'Fats',
          cals: fatsCals,
          pct: fatsCals / total,
          color: AppTheme.fatsColor,
        ),
      ],
    );
  }
}

class _PieSegment extends StatelessWidget {
  final String label;
  final int cals;
  final double pct;
  final Color color;

  const _PieSegment({
    required this.label,
    required this.cals,
    required this.pct,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return GroupRow(
      leading: Container(
        width: 10,
        height: 10,
        decoration: BoxDecoration(color: color, shape: BoxShape.circle),
      ),
      title: label,
      subtitle: '${formatCount(cals)} kcal',
      trailing: Text(
        '${(pct * 100).round()}%',
        style: AppTheme.text.body.copyWith(
          fontWeight: FontWeights.semibold,
          fontFeatures: _tabular,
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────
// LOGGED MEAL ROW
// ─────────────────────────────────────────────
class _LoggedMealRow extends StatelessWidget {
  final FoodItem food;
  const _LoggedMealRow({required this.food});

  @override
  Widget build(BuildContext context) {
    return GroupRow(
      title: displayName(food.name),
      subtitle:
          '${food.consumedAmount.toStringAsFixed(food.consumedAmount % 1 == 0 ? 0 : 1)} ${food.consumedUnit} · '
          '${food.protein}g protein · ${food.carbs}g carbs · ${food.fats}g fat',
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (food.isAiLogged) ...[
            Icon(Icons.auto_awesome_outlined, size: 14, color: AppTheme.info),
            const SizedBox(width: Space.s4),
          ],
          Text(
            '${formatCount(food.calories)} kcal',
            style: AppTheme.text.body.copyWith(
              fontWeight: FontWeights.semibold,
              fontFeatures: _tabular,
            ),
          ),
        ],
      ),
    );
  }
}
