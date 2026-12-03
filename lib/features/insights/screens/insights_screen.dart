import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:fitme/core/theme/app_theme.dart';
import 'package:fitme/core/widgets/grouped.dart';
import 'package:fitme/features/dashboard/providers/user_provider.dart';
import 'package:fitme/features/nutrition/models/food_item.dart';
import 'package:fitme/features/nutrition/repositories/nutrition_repository.dart';
import 'package:fitme/features/consistency/providers/consistency_provider.dart';
import 'package:fitme/features/consistency/models/consistency_models.dart';
import 'package:fitme/features/insights/services/year_summary.dart';
import 'package:fitme/features/gamification/screens/wrapped_screen.dart';
import 'package:fitme/features/insights/screens/diet_analysis_screen.dart';
import 'package:fitme/features/insights/screens/diet_plan_screen.dart';
import 'package:fitme/features/recipes/screens/recipes_screen.dart';
import 'package:fitme/features/workout/repositories/workout_repository.dart';
import 'package:fitme/features/workout/screens/ai_plan_screen.dart';
import 'package:fitme/features/workout/screens/strength_screen.dart';
import 'package:fitme/core/models/user_profile.dart';

// Period selection
enum InsightsPeriod { week, twoWeeks, month }

class InsightsPeriodNotifier extends Notifier<InsightsPeriod> {
  @override
  InsightsPeriod build() => InsightsPeriod.week;

  void set(InsightsPeriod period) => state = period;
}

final insightsPeriodProvider =
    NotifierProvider<InsightsPeriodNotifier, InsightsPeriod>(
      InsightsPeriodNotifier.new,
    );

final insightsDataProvider = FutureProvider<List<DayMacros>>((ref) async {
  final period = ref.watch(insightsPeriodProvider);
  final days = period == InsightsPeriod.week
      ? 7
      : period == InsightsPeriod.twoWeeks
      ? 14
      : 30;
  final repo = NutritionRepository();
  final workoutRepo = WorkoutRepository();
  final now = DateTime.now();
  final result = <DayMacros>[];

  for (int i = days - 1; i >= 0; i--) {
    final date = now.subtract(Duration(days: i));
    final dateStr = FoodItem.dateFor(date);
    final meals = await repo.getLogsForDate(dateStr);
    final workouts = await workoutRepo.getWorkoutsForDate(dateStr);
    final isActive = ActiveDayEvaluator.isActiveDay(meals, workouts: workouts);

    int cals = 0, pro = 0, carbs = 0, fats = 0, vol = 0, sets = 0;
    for (final m in meals) {
      cals += m.calories;
      pro += m.protein;
      carbs += m.carbs;
      fats += m.fats;
    }
    for (final w in workouts) {
      vol += w.totalVolume;
      sets += w.totalSets;
    }
    result.add(
      DayMacros(
        date: date,
        calories: isActive
            ? cals.round()
            : 0, // Mark as 0 if not "active day" to match streak logic
        protein: pro.round(),
        carbs: carbs.round(),
        fats: fats.round(),
        workoutVolume: vol,
        workoutSets: sets,
        workoutCount: workouts.length,
      ),
    );
  }
  return result;
});

final workoutInsightsProvider = FutureProvider<Map<String, dynamic>>((
  ref,
) async {
  final period = ref.watch(insightsPeriodProvider);
  final days = period == InsightsPeriod.week
      ? 7
      : period == InsightsPeriod.twoWeeks
      ? 14
      : 30;
  final workoutRepo = WorkoutRepository();
  final now = DateTime.now();
  final startDate = now.subtract(Duration(days: days - 1));

  final workouts = await workoutRepo.getWorkoutsForRange(startDate, now);

  int totalVolume = 0;
  int totalSets = 0;
  for (final w in workouts) {
    totalVolume += w.totalVolume;
    totalSets += w.totalSets;
  }

  return {'count': workouts.length, 'volume': totalVolume, 'sets': totalSets};
});

class InsightsScreen extends ConsumerWidget {
  const InsightsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profile = ref.watch(userProfileProvider).value;
    final period = ref.watch(insightsPeriodProvider);
    final dataAsync = ref.watch(insightsDataProvider);

    return Scaffold(
      backgroundColor: AppTheme.background,
      body: SafeArea(
        bottom: false, // content scrolls under the floating tab bar
        child: SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          padding: EdgeInsets.only(
            bottom: MediaQuery.paddingOf(context).bottom + Space.s24,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const LargeTitle('Insights'),
              const SizedBox(height: Space.s8),

              // ── Streak + year summary ───────────────
              const _YearSummaryCard(),

              // ── AI diet tools (moved off the home page) ─────
              const GroupHeader('Tools'),
              const _DietToolsGroup(),

              // ── AI workout coach (moved off the workout page) ─
              const GroupHeader('Coach'),
              const _CoachGroup(),

              // ── Re-balancer summary ─────────────────
              if (profile != null) _RebalancerCard(profile: profile),

              // ── Period selector ─────────────────────
              const GroupHeader('Trends'),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: Space.page),
                child: _PeriodSelector(selected: period),
              ),
              const SizedBox(height: Space.s16),

              // ── Charts ──────────────────────────────
              dataAsync.when(
                loading: () => Center(
                  child: Padding(
                    padding: const EdgeInsets.all(Space.s40),
                    child: CircularProgressIndicator(
                      color: AppTheme.textSecondary,
                    ),
                  ),
                ),
                error: (e, _) => Padding(
                  padding: const EdgeInsets.symmetric(horizontal: Space.page),
                  child: Text(
                    '$e',
                    style: AppTheme.text.body.copyWith(color: AppTheme.error),
                  ),
                ),
                data: (data) => Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    InsetGroup(
                      children: [
                        _MacroChart(
                          data: data,
                          macro: 'calories',
                          color: AppTheme.caloriesColor,
                          goal: profile?.dynamicCalories ?? 2000,
                          label: 'Calories (kcal)',
                        ),
                        _MacroChart(
                          data: data,
                          macro: 'protein',
                          color: AppTheme.proteinColor,
                          goal: profile?.dynamicProtein ?? 150,
                          label: 'Protein (g)',
                        ),
                        _MacroChart(
                          data: data,
                          macro: 'carbs',
                          color: AppTheme.carbsColor,
                          goal: profile?.dynamicCarbs ?? 200,
                          label: 'Carbs (g)',
                        ),
                        _MacroChart(
                          data: data,
                          macro: 'fats',
                          color: AppTheme.fatsColor,
                          goal: profile?.dynamicFats ?? 55,
                          label: 'Fats (g)',
                        ),
                      ],
                    ),
                    const GroupHeader('Workouts'),
                    InsetGroup(
                      children: [
                        _MacroChart(
                          data: data,
                          macro: 'volume',
                          color: AppTheme.success,
                          goal: 5000,
                          label: 'Workout Volume (kg)',
                        ),
                        _MacroChart(
                          data: data,
                          macro: 'sets',
                          color: AppTheme.textSecondary,
                          goal: 15,
                          label: 'Total Sets',
                        ),
                      ],
                    ),
                    _SummaryStats(data: data, profile: profile),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────
// YEAR SUMMARY CARD (streak + this year's totals; tap for the full recap)
// ─────────────────────────────────────────────
class _YearSummaryCard extends ConsumerWidget {
  const _YearSummaryCard();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final snap = ref.watch(consistencySnapshotProvider).value;
    final yearAsync = ref.watch(yearSummaryProvider);

    return InsetGroup(
      onTap: () => Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => const Scaffold(body: WrappedScreen()),
        ),
      ),
      children: [
        // Streak row
        Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: Space.s16,
            vertical: Space.s12,
          ),
          child: Row(
            children: [
              Container(
                width: Space.s40,
                height: Space.s40,
                decoration: BoxDecoration(
                  color: TileColors.orange,
                  borderRadius: BorderRadius.circular(Radii.sm + 2),
                ),
                child: const Icon(
                  Icons.local_fire_department_rounded,
                  color: TileColors.glyph,
                  size: 24,
                ),
              ),
              const SizedBox(width: Space.s12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${snap?.currentStreak ?? 0}-day streak',
                      style: AppTheme.text.subheading.copyWith(
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                    const SizedBox(height: Space.s2),
                    Text(
                      'Longest ${snap?.longestStreak ?? 0} • '
                      'Momentum ${(snap?.momentum ?? 0).toInt()}%',
                      style: AppTheme.text.label,
                    ),
                  ],
                ),
              ),
              Icon(
                Icons.chevron_right_rounded,
                color: AppTheme.textDisabled,
                size: 20,
              ),
            ],
          ),
        ),
        // 2x2 stat grid
        yearAsync.when(
          data: (y) => Padding(
            padding: const EdgeInsets.all(Space.s16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('${y.year} so far', style: AppTheme.text.overline),
                const SizedBox(height: Space.s12),
                Row(
                  children: [
                    _YearStat(
                      icon: Icons.event_available_outlined,
                      color: TileColors.green,
                      label: 'Days logged',
                      value: formatCount(y.daysLogged),
                    ),
                    _YearStat(
                      icon: Icons.egg_outlined,
                      color: AppTheme.proteinColor,
                      label: 'Protein-goal days',
                      value: formatCount(y.proteinGoalDays),
                    ),
                  ],
                ),
                const SizedBox(height: Space.s16),
                Row(
                  children: [
                    _YearStat(
                      icon: Icons.local_fire_department_outlined,
                      color: TileColors.orange,
                      label: 'Avg kcal / day',
                      value: formatCount(y.avgCalories),
                    ),
                    _YearStat(
                      icon: Icons.fitness_center_outlined,
                      color: TileColors.purple,
                      label: 'Workouts',
                      value: formatCount(y.workouts),
                    ),
                  ],
                ),
              ],
            ),
          ),
          loading: () => const SizedBox(height: Space.s40),
          error: (_, _) => const SizedBox.shrink(),
        ),
      ],
    );
  }
}

class _CoachGroup extends StatelessWidget {
  const _CoachGroup();

  @override
  Widget build(BuildContext context) {
    return InsetGroup(
      separatorIndent: IconTile.separatorIndent,
      children: [
        GroupRow(
          leading: const IconTile(Icons.auto_awesome_outlined, TileColors.purple),
          title: 'AI Workout Plans',
          subtitle: 'Generate a weekly plan for your goal',
          chevron: true,
          onTap: () => AiPlansScreen.open(context),
        ),
        GroupRow(
          leading: const IconTile(Icons.emoji_events_outlined, TileColors.yellow),
          title: 'Strength & PRs',
          subtitle: 'PRs, trends and set analysis',
          chevron: true,
          onTap: () => StrengthScreen.open(context),
        ),
      ],
    );
  }
}

class _DietToolsGroup extends StatelessWidget {
  const _DietToolsGroup();

  @override
  Widget build(BuildContext context) {
    Widget tool(IconData icon, Color color, String label, Widget screen) =>
        GroupRow(
          leading: IconTile(icon, color),
          title: label,
          chevron: true,
          onTap: () => Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => screen),
          ),
        );

    return InsetGroup(
      separatorIndent: IconTile.separatorIndent,
      children: [
        tool(
          Icons.analytics_outlined,
          TileColors.indigo,
          'Analyse Diet',
          const DietAnalysisScreen(),
        ),
        tool(
          Icons.restaurant_menu_outlined,
          TileColors.green,
          'Diet Plan',
          const DietPlanScreen(),
        ),
        tool(
          Icons.menu_book_outlined,
          TileColors.orange,
          'Recipes',
          const RecipesScreen(),
        ),
      ],
    );
  }
}

class _YearStat extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String label;
  final String value;
  const _YearStat({
    required this.icon,
    required this.color,
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Tinted to pass 3:1 against the card in both appearances.
          Icon(icon, size: 18, color: AppTheme.readable(color)),
          const SizedBox(height: Space.s4),
          Text(
            value,
            style: AppTheme.text.statMedium.copyWith(
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
          Text(label, style: AppTheme.text.label, maxLines: 1),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────
// RE-BALANCER SUMMARY
// ─────────────────────────────────────────────
class _RebalancerCard extends StatelessWidget {
  final UserProfile profile;
  const _RebalancerCard({required this.profile});

  @override
  Widget build(BuildContext context) {
    final caloriesDiff = profile.dynamicCalories - profile.dailyCalories;
    final proteinDiff = profile.dynamicProtein - profile.dailyProtein;
    final carbsDiff = profile.dynamicCarbs - profile.dailyCarbs;
    final fatsDiff = profile.dynamicFats - profile.dailyFats;

    final isAdjusted =
        caloriesDiff != 0 ||
        proteinDiff != 0 ||
        carbsDiff != 0 ||
        fatsDiff != 0;

    if (!isAdjusted) return const SizedBox();

    String fmt(int v) => v > 0 ? '+$v' : '$v';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const GroupHeader('Weekly re-balancer'),
        InsetGroup(
          children: [
            GroupRow(
              leading: const IconTile(Icons.balance_outlined, TileColors.green),
              title: 'Active',
              subtitle: 'Compensating for earlier activity this week',
            ),
            _AdjustRow('Calories', fmt(caloriesDiff), 'kcal'),
            _AdjustRow('Protein', fmt(proteinDiff), 'g'),
            _AdjustRow('Carbs', fmt(carbsDiff), 'g'),
            _AdjustRow('Fats', fmt(fatsDiff), 'g'),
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
            'The rebalancer spreads your calorie debt/credit across remaining days to help you hit your weekly average goal safely.',
            style: AppTheme.text.caption,
          ),
        ),
      ],
    );
  }
}

class _AdjustRow extends StatelessWidget {
  final String label;
  final String value;
  final String unit;
  const _AdjustRow(this.label, this.value, this.unit);

  @override
  Widget build(BuildContext context) {
    final isIncrease = value.startsWith('+');
    return GroupRow(
      title: label,
      trailing: Text(
        '$value $unit',
        style: AppTheme.text.body.copyWith(
          color: isIncrease ? AppTheme.success : AppTheme.warning,
          fontWeight: FontWeights.semibold,
          fontFeatures: const [FontFeature.tabularFigures()],
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────
// PERIOD SELECTOR (neutral segmented control)
// ─────────────────────────────────────────────
class _PeriodSelector extends ConsumerWidget {
  final InsightsPeriod selected;
  const _PeriodSelector({required this.selected});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    const options = [
      (InsightsPeriod.week, '1 Week'),
      (InsightsPeriod.twoWeeks, '2 Weeks'),
      (InsightsPeriod.month, '1 Month'),
    ];

    return Container(
      padding: const EdgeInsets.all(Space.s2),
      decoration: BoxDecoration(
        color: AppTheme.surfaceSecondary,
        borderRadius: BorderRadius.circular(Radii.sm + Space.s2),
      ),
      child: Row(
        children: options.map((o) {
          final isSelected = selected == o.$1;
          return Expanded(
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () => ref.read(insightsPeriodProvider.notifier).set(o.$1),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                padding: const EdgeInsets.symmetric(vertical: Space.s8),
                decoration: BoxDecoration(
                  color: isSelected
                      ? (AppTheme.isLight
                            ? AppTheme.surface
                            : AppTheme.surfaceElevated)
                      : AppTheme.surfaceSecondary.withValues(alpha: 0),
                  borderRadius: BorderRadius.circular(Radii.sm),
                  boxShadow: isSelected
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
                  o.$2,
                  style: AppTheme.text.label.copyWith(
                    color: isSelected
                        ? AppTheme.textPrimary
                        : AppTheme.textSecondary,
                    fontWeight: isSelected
                        ? FontWeights.semibold
                        : FontWeights.medium,
                  ),
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }
}

// ─────────────────────────────────────────────
// MACRO LINE CHART (custom painter)
// ─────────────────────────────────────────────
class _MacroChart extends StatelessWidget {
  final List<DayMacros> data;
  final String macro;
  final Color color;
  final int goal;
  final String label;

  const _MacroChart({
    required this.data,
    required this.macro,
    required this.color,
    required this.goal,
    required this.label,
  });

  List<int> get _values => data.map((d) {
    switch (macro) {
      case 'calories':
        return d.calories;
      case 'protein':
        return d.protein;
      case 'carbs':
        return d.carbs;
      case 'fats':
        return d.fats;
      case 'volume':
        return d.workoutVolume;
      case 'sets':
        return d.workoutSets;
      default:
        return 0;
    }
  }).toList();

  @override
  Widget build(BuildContext context) {
    final values = _values;
    final avg = values.isEmpty
        ? 0
        : (values.reduce((a, b) => a + b) / values.length).round();
    final maxVal = values.isEmpty
        ? goal
        : values.reduce((a, b) => a > b ? a : b);
    final chartMax = (maxVal * 1.2).round() < goal
        ? goal
        : (maxVal * 1.2).round();

    const tabular = [FontFeature.tabularFigures()];

    return Padding(
      padding: const EdgeInsets.all(Space.s16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  label,
                  style: AppTheme.text.body.copyWith(
                    fontWeight: FontWeights.semibold,
                  ),
                ),
              ),
              Text(
                'avg ${formatCount(avg)}',
                style: AppTheme.text.label.copyWith(
                  color: AppTheme.readable(color),
                  fontWeight: FontWeights.semibold,
                  fontFeatures: tabular,
                ),
              ),
            ],
          ),
          const SizedBox(height: Space.s16),
          SizedBox(
            height: 100,
            child: CustomPaint(
              size: const Size(double.infinity, 100),
              painter: _LinePainter(
                values: values,
                goal: goal,
                maxVal: chartMax,
                color: color,
                gridColor: AppTheme.border,
              ),
            ),
          ),
          const SizedBox(height: Space.s8),
          // X-axis labels (first and last date)
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                _shortDate(data.first.date),
                style: AppTheme.text.caption.copyWith(fontFeatures: tabular),
              ),
              Text(
                'Goal: ${formatCount(goal)}',
                style: AppTheme.text.caption.copyWith(
                  color: AppTheme.readable(color),
                  fontFeatures: tabular,
                ),
              ),
              Text(
                _shortDate(data.last.date),
                style: AppTheme.text.caption.copyWith(fontFeatures: tabular),
              ),
            ],
          ),
        ],
      ),
    );
  }

  String _shortDate(DateTime d) => '${d.day}/${d.month}';
}

class _LinePainter extends CustomPainter {
  final List<int> values;
  final int goal;
  final int maxVal;
  final Color color;
  final Color gridColor;

  _LinePainter({
    required this.values,
    required this.goal,
    required this.maxVal,
    required this.color,
    required this.gridColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (values.isEmpty) return;

    // Gridlines: top, middle, baseline.
    final gridPaint = Paint()
      ..color = gridColor
      ..strokeWidth = 0.5;
    for (final f in const [0.0, 0.5, 1.0]) {
      final y = size.height * f;
      canvas.drawLine(Offset(0, y), Offset(size.width, y), gridPaint);
    }

    final goalY = size.height - (goal / maxVal * size.height);

    // Goal line (dashed)
    final goalPaint = Paint()
      ..color = color.withValues(alpha: 0.4)
      ..strokeWidth = 1;
    for (double x = 0; x < size.width; x += 10) {
      canvas.drawLine(
        Offset(x, goalY),
        Offset((x + 6).clamp(0, size.width), goalY),
        goalPaint,
      );
    }

    // Fill area
    final fillPath = Path();
    final stepX = size.width / (values.length - 1).clamp(1, 9999);

    fillPath.moveTo(0, size.height);
    for (int i = 0; i < values.length; i++) {
      final x = i * stepX;
      final y =
          size.height -
          (values[i] / maxVal * size.height).clamp(0, size.height);
      if (i == 0) {
        fillPath.lineTo(x, y);
      } else {
        final prevX = (i - 1) * stepX;
        final prevY =
            size.height -
            (values[i - 1] / maxVal * size.height).clamp(0, size.height);
        final cpX = (prevX + x) / 2;
        fillPath.cubicTo(cpX, prevY, cpX, y, x, y);
      }
    }
    fillPath.lineTo((values.length - 1) * stepX, size.height);
    fillPath.close();

    // Subtle fade under the line.
    canvas.drawPath(
      fillPath,
      Paint()
        ..shader = LinearGradient(
          colors: [color.withValues(alpha: 0.12), color.withValues(alpha: 0.0)],
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
        ).createShader(Rect.fromLTWH(0, 0, size.width, size.height))
        ..style = PaintingStyle.fill,
    );

    // Line
    final linePaint = Paint()
      ..color = color
      ..strokeWidth = 2
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;
    final linePath = Path();
    for (int i = 0; i < values.length; i++) {
      final x = i * stepX;
      final y =
          size.height -
          (values[i] / maxVal * size.height).clamp(0, size.height);
      if (i == 0) {
        linePath.moveTo(x, y);
      } else {
        final prevX = (i - 1) * stepX;
        final prevY =
            size.height -
            (values[i - 1] / maxVal * size.height).clamp(0, size.height);
        final cpX = (prevX + x) / 2;
        linePath.cubicTo(cpX, prevY, cpX, y, x, y);
      }
    }
    canvas.drawPath(linePath, linePaint);

    // Dots
    final dotPaint = Paint()
      ..color = color
      ..style = PaintingStyle.fill;
    for (int i = 0; i < values.length; i++) {
      final x = i * stepX;
      final y =
          size.height -
          (values[i] / maxVal * size.height).clamp(0, size.height);
      canvas.drawCircle(Offset(x, y), 2.5, dotPaint);
    }
  }

  @override
  bool shouldRepaint(_LinePainter old) =>
      old.values != values ||
      old.color != color ||
      old.gridColor != gridColor ||
      old.goal != goal ||
      old.maxVal != maxVal;
}

// ─────────────────────────────────────────────
// SUMMARY STATS
// ─────────────────────────────────────────────
class _SummaryStats extends StatelessWidget {
  final List<DayMacros> data;
  final dynamic profile;
  const _SummaryStats({required this.data, required this.profile});

  @override
  Widget build(BuildContext context) {
    if (data.isEmpty || profile == null) return const SizedBox();

    final daysLogged = data.where((d) => d.calories > 0).length;
    final avgProtein = data.isEmpty
        ? 0
        : (data.map((d) => d.protein).reduce((a, b) => a + b) / data.length)
              .round();
    final goalHits = data
        .where((d) => d.protein >= (profile?.dynamicProtein ?? 150))
        .length;

    final totalWorkouts = data.fold<int>(0, (sum, d) => sum + d.workoutCount);
    final totalVolume = data.fold<int>(0, (sum, d) => sum + d.workoutVolume);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const GroupHeader('Period summary'),
        InsetGroup(
          children: [
            _SummaryRow('Days logged', '$daysLogged / ${data.length}'),
            _SummaryRow('Avg. protein', '${avgProtein}g / day'),
            _SummaryRow('Protein goal hit', '$goalHits / ${data.length} days'),
            _SummaryRow('Total Workouts', '$totalWorkouts'),
            _SummaryRow(
              'Total Volume',
              '${(totalVolume / 1000).toStringAsFixed(1)}k kg',
            ),
          ],
        ),
      ],
    );
  }
}

class _SummaryRow extends StatelessWidget {
  final String label;
  final String value;
  const _SummaryRow(this.label, this.value);

  @override
  Widget build(BuildContext context) {
    return GroupRow(
      title: label,
      trailing: Text(
        value,
        style: AppTheme.text.body.copyWith(
          color: AppTheme.textSecondary,
          fontFeatures: const [FontFeature.tabularFigures()],
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────
// DATA MODEL
// ─────────────────────────────────────────────
class DayMacros {
  final DateTime date;
  final int calories,
      protein,
      carbs,
      fats,
      workoutVolume,
      workoutSets,
      workoutCount;
  const DayMacros({
    required this.date,
    required this.calories,
    required this.protein,
    required this.carbs,
    required this.fats,
    required this.workoutVolume,
    required this.workoutSets,
    required this.workoutCount,
  });
}
