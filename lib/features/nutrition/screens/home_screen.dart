import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'dart:math' as math;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:fitme/core/theme/managers/theme_manager.dart';
import 'package:fitme/core/theme/app_text_styles.dart';
import 'package:fitme/core/models/user_profile.dart';
import 'package:fitme/features/dashboard/providers/user_provider.dart';
import 'package:fitme/features/nutrition/providers/nutrition_provider.dart';
import 'package:fitme/features/nutrition/screens/macro_detail_screen.dart';
import 'package:fitme/features/nutrition/screens/quantity_selection_screen.dart';
import 'package:fitme/features/streak/screens/streak_screen.dart';
import 'package:fitme/features/consistency/providers/consistency_provider.dart';
import 'package:fitme/features/consistency/models/consistency_models.dart' show StreakTier;
import 'package:fitme/features/nutrition/models/food_item.dart';
import 'package:fitme/core/models/exercise.dart';
import 'package:fitme/core/models/workout.dart';
import 'package:fitme/core/widgets/grouped.dart';
import 'package:fitme/features/home/home_mode.dart';
import 'package:fitme/features/home/widgets/week_calendar.dart';
import 'package:fitme/features/workout/providers/workout_log_provider.dart';
import 'package:fitme/features/workout/widgets/quick_workout_sheet.dart';
import 'package:fitme/features/workout/screens/ai_plan_screen.dart';
import 'package:fitme/features/workout/screens/strength_screen.dart';
import 'package:fitme/core/theme/app_theme.dart';

class _DismissedMealsNotifier extends Notifier<Set<String>> {
  @override
  Set<String> build() => {};
  void add(String id) => state = {...state, id};
}

final dismissedMealsProvider =
    NotifierProvider<_DismissedMealsNotifier, Set<String>>(
      _DismissedMealsNotifier.new,
    );

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  double _logoOffset = 0.0;

  @override
  void initState() {
    super.initState();
    _logoOffset = ref.read(homeModeProvider) == HomeMode.workout ? 1.0 : 0.0;
  }

  void _onLogoDragUpdate(DragUpdateDetails details) {
    setState(() {
      _logoOffset += details.primaryDelta! / 200;
      _logoOffset = _logoOffset.clamp(0.0, 1.0);
    });
  }

  void _toggleSide() {
    HapticFeedback.selectionClick();
    final toWorkout = _logoOffset < 0.5;
    setState(() => _logoOffset = toWorkout ? 1.0 : 0.0);
    ref.read(homeModeProvider.notifier).set(
      toWorkout ? HomeMode.workout : HomeMode.diet,
    );
  }

  void _onLogoDragEnd(DragEndDetails details) {
    if (_logoOffset > 0.5) {
      setState(() => _logoOffset = 1.0);
      ref.read(homeModeProvider.notifier).set(HomeMode.workout);
      HapticFeedback.mediumImpact();
    } else {
      setState(() => _logoOffset = 0.0);
      ref.read(homeModeProvider.notifier).set(HomeMode.diet);
      HapticFeedback.mediumImpact();
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = ThemeManager.instance.activeTheme;
    final userAsync = ref.watch(userProfileProvider);
    final selectedDate = ref.watch(selectedDateProvider);
    final mode = ref.watch(homeModeProvider);

    final snapshotAsync = ref.watch(consistencySnapshotProvider);
    final debugLevel = ref.watch(debugStreakLevelProvider);

    // Level 0-5 based on tier/thresholds
    final currentStreakLevel =
        debugLevel ?? _levelFor(snapshotAsync.value?.currentStreak ?? 0);
    final streakCount = snapshotAsync.value?.currentStreak ?? 0;

    return userAsync.when(
      loading: () => Scaffold(
        backgroundColor: theme.colors.backgroundPrimary,
        body: Center(
          child: CircularProgressIndicator(color: theme.colors.accent),
        ),
      ),
      error: (e, _) => Scaffold(
        backgroundColor: theme.colors.backgroundPrimary,
        body: Center(
          child: Text('$e', style: TextStyle(color: theme.colors.error)),
        ),
      ),
      data: (profile) {
        if (profile == null) return const SizedBox();

        return Scaffold(
          backgroundColor: theme.colors.backgroundPrimary,
          body: SafeArea(
            bottom: false, // content scrolls under the floating tab bar
            child: Column(
              children: [
                // ── Header ──────────────────────────────────────────
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: Space.s16,
                    vertical: Space.s12,
                  ),
                  child: SizedBox(
                    height: 64,
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        // ── Issue 6: Streak icon + count ──────────
                        Positioned(
                          right: 0,
                          child: Opacity(
                            opacity: (1 - _logoOffset).clamp(0.0, 1.0),
                            child: GestureDetector(
                              onTap: () {
                                HapticFeedback.lightImpact();
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (_) => const StreakScreen(),
                                  ),
                                );
                              },
                              behavior: HitTestBehavior.opaque,
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                crossAxisAlignment: CrossAxisAlignment.center,
                                children: [
                                  // Streak count shown to the left of dumbbell
                                  if (streakCount > 0)
                                    Padding(
                                      padding: const EdgeInsets.only(right: Space.s4),
                                      child: Text(
                                        '$streakCount',
                                        style: TextStyle(
                                          color: theme.colors.textPrimary
                                              .withValues(alpha: 0.85),
                                          fontSize: TypeScale.title,
                                          fontWeight: FontWeight.w700,
                                          letterSpacing: -0.3,
                                        ),
                                      ),
                                    ),
                                  // The streak mark: large enough to read as
                                  // the 3D dumbbell, solid-shaded for dark mode.
                                  SizedBox(
                                    width: 96,
                                    height: 48,
                                    child: FitMe3DModel(
                                      key: ValueKey(
                                        'home_streak_$currentStreakLevel',
                                      ),
                                      level: currentStreakLevel,
                                      angleX: -0.15,
                                      angleY: -0.35,
                                      interactive: false,
                                      autoRotate: true,
                                      drawText: false,
                                      drawWireframe: false,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                        // ── FitMe draggable logo ──────────────────
                        Align(
                          alignment:
                              Alignment.lerp(
                                Alignment.centerLeft,
                                Alignment.centerRight,
                                _logoOffset,
                              ) ??
                              Alignment.centerLeft,
                          child: GestureDetector(
                            onHorizontalDragUpdate: _onLogoDragUpdate,
                            onHorizontalDragEnd: _onLogoDragEnd,
                            // Tapping also switches sides, so the slider
                            // isn't a hidden gesture.
                            onTap: _toggleSide,
                            child: Container(
                              color: Colors.transparent,
                              child: Column(
                                crossAxisAlignment: _logoOffset < 0.5
                                    ? CrossAxisAlignment.start
                                    : CrossAxisAlignment.end,
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    'FitMe',
                                    style: theme.textStyles.logo.copyWith(
                                      fontSize: TypeScale.largeTitle,
                                      fontWeight: FontWeights.bold,
                                      letterSpacing: -1.0,
                                    ),
                                  ),
                                  // Current side + a drawn swap glyph: tap or
                                  // drag the wordmark to switch.
                                  Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Text(
                                        mode == HomeMode.diet ? 'Diet' : 'Workout',
                                        style: theme.textStyles.label.copyWith(
                                          color: AppTheme.isLight
                                              ? AppTheme.accentDark
                                              : AppTheme.accent,
                                          fontWeight: FontWeights.semibold,
                                        ),
                                      ),
                                      const SizedBox(width: Space.s4),
                                      Icon(
                                        Icons.swap_horiz_rounded,
                                        size: 16,
                                        color: AppTheme.isLight
                                            ? AppTheme.accentDark
                                            : AppTheme.accent,
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),

                // Content
                Expanded(
                  child: AnimatedSwitcher(
                    duration: const Duration(milliseconds: 300),
                    child: mode == HomeMode.diet
                        ? _FoodPage(
                            key: const ValueKey('diet'),
                            profile: profile,
                            selectedDate: selectedDate,
                          )
                        : _WorkoutPage(
                            key: const ValueKey('workout'),
                            profile: profile,
                            selectedDate: selectedDate,
                          ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

// ─────────────────────────────────────────────
// FOOD PAGE
// ─────────────────────────────────────────────
class _FoodPage extends ConsumerWidget {
  final UserProfile profile;
  final DateTime selectedDate;

  const _FoodPage({
    super.key,
    required this.profile,
    required this.selectedDate,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final totals = ref.watch(dailyTotalsProvider);
    final mealsAsync = ref.watch(nutritionProvider);
    final dismissedIds = ref.watch(dismissedMealsProvider);

    return CustomScrollView(
      physics: const BouncingScrollPhysics(),
      slivers: [
        const SliverToBoxAdapter(child: WeekCalendar(mode: HomeMode.diet)),
        const SliverToBoxAdapter(child: SizedBox(height: Space.s16)),
        SliverToBoxAdapter(
          child: _DietSummaryCard(
            profile: profile,
            totals: totals,
            selectedDate: selectedDate,
          ),
        ),
        const SliverToBoxAdapter(child: GroupHeader('Logged')),
        SliverToBoxAdapter(
          child: mealsAsync.when(
            data: (meals) {
              final visible = meals
                  .where(
                    (m) =>
                        m.name.toLowerCase() != 'water' &&
                        !dismissedIds.contains(m.id),
                  )
                  .toList();
              if (visible.isEmpty) {
                return const _EmptyGroup(
                  icon: Icons.restaurant_rounded,
                  text: 'Nothing logged yet. Tap Scan or Search to add a meal.',
                );
              }
              return InsetGroup(
                children: [for (final m in visible) _LoggedMealRow(meal: m)],
              );
            },
            loading: () => const SizedBox(height: Space.s48),
            error: (e, _) => _EmptyGroup(
              icon: Icons.error_outline_rounded,
              text: "Couldn't load meals: $e",
            ),
          ),
        ),
        SliverToBoxAdapter(child: SizedBox(height: MediaQuery.paddingOf(context).bottom + Space.s24)),
      ],
    );
  }
}

/// Calories left in one ring, macros as slim bars, water with a quick add.
class _DietSummaryCard extends StatelessWidget {
  final UserProfile profile;
  final Map<String, int> totals;
  final DateTime selectedDate;

  const _DietSummaryCard({
    required this.profile,
    required this.totals,
    required this.selectedDate,
  });

  @override
  Widget build(BuildContext context) {
    final eaten = totals['calories'] ?? 0;
    final goal = profile.dynamicCalories;
    final left = goal - eaten;
    final over = left < 0;

    void openDetails() => Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const MacroDetailScreen()),
    );

    return InsetGroup(
      children: [
        InkWell(
          onTap: openDetails,
          child: Padding(
            padding: const EdgeInsets.all(Space.s16),
            child: Row(
              children: [
                SummaryRing(
                  progress: goal <= 0 ? 0 : eaten / goal,
                  value: formatCount(left.abs()),
                  caption: over ? 'kcal over' : 'kcal left',
                  color: over ? AppTheme.error : AppTheme.caloriesColor,
                ),
                const SizedBox(width: Space.s20),
                Expanded(
                  child: Column(
                    children: [
                      MetricBar(
                        label: 'Protein',
                        current: totals['protein'] ?? 0,
                        goal: profile.dynamicProtein,
                        unit: 'g',
                        color: AppTheme.proteinColor,
                        overIsBad: false,
                      ),
                      const SizedBox(height: Space.s12),
                      MetricBar(
                        label: 'Carbs',
                        current: totals['carbs'] ?? 0,
                        goal: profile.dynamicCarbs,
                        unit: 'g',
                        color: AppTheme.carbsColor,
                      ),
                      const SizedBox(height: Space.s12),
                      MetricBar(
                        label: 'Fats',
                        current: totals['fats'] ?? 0,
                        goal: profile.dynamicFats,
                        unit: 'g',
                        color: AppTheme.fatsColor,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        _WaterRow(selectedDate: selectedDate, current: totals['water'] ?? 0),
      ],
    );
  }
}

/// Water progress with a one-tap +250 ml.
class _WaterRow extends ConsumerWidget {
  final DateTime selectedDate;
  final int current;
  const _WaterRow({required this.selectedDate, required this.current});

  static const _goalMl = 2500;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(Space.s16, Space.s12, Space.s12, Space.s12),
      child: Row(
        children: [
          Icon(Icons.water_drop_rounded, color: AppTheme.waterColor, size: 20),
          const SizedBox(width: Space.s12),
          Expanded(
            child: MetricBar(
              label: 'Water',
              current: current,
              goal: _goalMl,
              unit: 'ml',
              color: AppTheme.waterColor,
              overIsBad: false,
            ),
          ),
          const SizedBox(width: Space.s12),
          _TintedPill(
            label: '+250 ml',
            onTap: () {
              HapticFeedback.lightImpact();
              ref.read(foodActionsProvider).logFood(
                FoodItem(
                  id: '${DateTime.now().millisecondsSinceEpoch}_${math.Random().nextInt(10000)}',
                  name: 'Water',
                  calories: 0,
                  protein: 0,
                  carbs: 0,
                  fats: 0,
                  consumedAmount: 250,
                  consumedUnit: 'ml',
                  dateString: FoodItem.dateFor(selectedDate),
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}

/// Small tinted capsule button (the accent marks it as tappable).
class _TintedPill extends StatelessWidget {
  final String label;
  final VoidCallback onTap;
  const _TintedPill({required this.label, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppTheme.accent.withValues(alpha: 0.14),
      borderRadius: BorderRadius.circular(Radii.pill),
      child: InkWell(
        borderRadius: BorderRadius.circular(Radii.pill),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: Space.s12, vertical: Space.s8),
          child: Text(
            label,
            style: AppTheme.text.label.copyWith(
              color: AppTheme.isLight ? AppTheme.accentDark : AppTheme.accent,
              fontWeight: FontWeights.semibold,
            ),
          ),
        ),
      ),
    );
  }
}

/// Quiet placeholder inside a group.
class _EmptyGroup extends StatelessWidget {
  final IconData icon;
  final String text;
  const _EmptyGroup({required this.icon, required this.text});

  @override
  Widget build(BuildContext context) {
    return InsetGroup(
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: Space.s16, vertical: Space.s24),
          child: Row(
            children: [
              Icon(icon, color: AppTheme.textDisabled),
              const SizedBox(width: Space.s12),
              Expanded(child: Text(text, style: AppTheme.text.bodySecondary)),
            ],
          ),
        ),
      ],
    );
  }
}

// ─────────────────────────────────────────────
// LOGGED MEAL ROW
// ─────────────────────────────────────────────
class _LoggedMealRow extends ConsumerWidget {
  final FoodItem meal;
  const _LoggedMealRow({required this.meal});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Dismissible(
      key: Key(meal.id),
      direction: DismissDirection.endToStart,
      onDismissed: (_) {
        ref.read(dismissedMealsProvider.notifier).add(meal.id);
        ref.read(foodActionsProvider).deleteFood(meal.id);
      },
      background: Container(
        color: AppTheme.error,
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: Space.s20),
        child: const Icon(Icons.delete_outline_rounded, color: Colors.white),
      ),
      child: GroupRow(
        title: displayName(meal.name),
        subtitle: '${meal.protein}g protein · ${meal.carbs}g carbs · ${meal.fats}g fat',
        leading: meal.isAiLogged
            ? Icon(Icons.auto_awesome_rounded, size: 18, color: AppTheme.info)
            : null,
        trailing: Text(
          '${formatCount(meal.calories)} kcal',
          style: AppTheme.text.body.copyWith(
            color: AppTheme.textSecondary,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
        onTap: () => Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => QuantitySelectionScreen(baseFood: meal, editItemId: meal.id),
          ),
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────
// WORKOUT PAGE
// ─────────────────────────────────────────────
class _WorkoutPage extends ConsumerWidget {
  final UserProfile profile;
  final DateTime selectedDate;

  const _WorkoutPage({
    super.key,
    required this.profile,
    required this.selectedDate,
  });

  /// Calories burned have no target (they're estimates and never drive
  /// goals), so the ring fills against 60 active minutes.
  static const _activeMinutesRingTarget = 60;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final totals = ref.watch(workoutDayTotalsProvider);
    final water = ref.watch(dailyTotalsProvider)['water'] ?? 0;
    final workoutsAsync = ref.watch(dayWorkoutsProvider);
    final cardioGoal = profile.dailyCardioMinutes;

    return CustomScrollView(
      physics: const BouncingScrollPhysics(),
      slivers: [
        const SliverToBoxAdapter(child: WeekCalendar(mode: HomeMode.workout)),
        const SliverToBoxAdapter(child: SizedBox(height: Space.s16)),
        SliverToBoxAdapter(
          child: InsetGroup(
            children: [
              Padding(
                padding: const EdgeInsets.all(Space.s16),
                child: Row(
                  children: [
                    SummaryRing(
                      progress: totals.activeMinutes / _activeMinutesRingTarget,
                      value: formatCount(totals.caloriesBurned),
                      caption: 'kcal burned',
                      color: AppTheme.accent,
                    ),
                    const SizedBox(width: Space.s20),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          MetricBar(
                            label: 'Cardio',
                            current: totals.cardioMinutes,
                            goal: cardioGoal <= 0 ? 1 : cardioGoal,
                            unit: 'min',
                            color: AppTheme.carbsColor,
                            overIsBad: false,
                          ),
                          const SizedBox(height: Space.s12),
                          MetricBar(
                            label: 'Active',
                            current: totals.activeMinutes,
                            goal: _activeMinutesRingTarget,
                            unit: 'min',
                            color: AppTheme.accent,
                            overIsBad: false,
                          ),
                          const SizedBox(height: Space.s8),
                          Text(
                            'Burn is an estimate and never changes food goals.',
                            style: AppTheme.text.caption,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              _WaterRow(selectedDate: selectedDate, current: water),
            ],
          ),
        ),
        const SliverToBoxAdapter(child: GroupHeader('Logged')),
        SliverToBoxAdapter(
          child: workoutsAsync.when(
            data: (workouts) => workouts.isEmpty
                ? const _EmptyGroup(
                    icon: Icons.fitness_center_rounded,
                    text: 'Nothing logged yet. Tap Log to add a workout.',
                  )
                : InsetGroup(
                    separatorIndent: Space.s48,
                    children: [
                      for (final w in workouts) _LoggedWorkoutRow(workout: w),
                    ],
                  ),
            loading: () => const SizedBox(height: Space.s48),
            error: (e, _) => _EmptyGroup(
              icon: Icons.error_outline_rounded,
              text: "Couldn't load workouts: $e",
            ),
          ),
        ),
        const SliverToBoxAdapter(child: GroupHeader('Coach')),
        SliverToBoxAdapter(
          child: InsetGroup(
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
          ),
        ),
        SliverToBoxAdapter(child: SizedBox(height: MediaQuery.paddingOf(context).bottom + Space.s24)),
      ],
    );
  }
}

class _LoggedWorkoutRow extends ConsumerWidget {
  final Workout workout;
  const _LoggedWorkoutRow({required this.workout});

  static String _fmt(double w) =>
      w == w.roundToDouble() ? '${w.toInt()}' : w.toStringAsFixed(1);

  static String _setsLine(Exercise ex) {
    final sets = ex.sets.map((s) {
      final reps = s.actualReps ?? s.targetReps;
      final kg = s.actualWeight ?? s.targetWeight;
      return kg > 0 ? '${_fmt(kg)}×$reps' : '$reps';
    });
    return '${ex.name}  ${sets.join(', ')}';
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final w = workout;
    final parts = <String>[
      w.isCardio ? 'Cardio' : w.intensity.label,
      '${w.durationMinutes} min',
      if (w.exercises.isNotEmpty)
        '${w.exercises.length} exercises'
      else if (w.exerciseCount != null)
        '${w.exerciseCount} exercises',
    ];

    return Dismissible(
      key: ValueKey(w.id),
      direction: DismissDirection.endToStart,
      background: Container(
        color: AppTheme.error,
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: Space.s20),
        child: const Icon(Icons.delete_outline_rounded, color: Colors.white),
      ),
      onDismissed: (_) => ref.read(workoutLogProvider).delete(w.id),
      child: InkWell(
        onTap: () => QuickWorkoutSheet.show(context, existing: w),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            GroupRow(
              leading: Icon(
                w.isCardio ? Icons.directions_run_rounded : Icons.fitness_center_rounded,
                color: AppTheme.textSecondary,
                size: 20,
              ),
              title: w.name,
              subtitle: parts.join(' · '),
              trailing: Text(
                '${formatCount(w.caloriesBurned)} kcal',
                style: AppTheme.text.body.copyWith(
                  color: AppTheme.textSecondary,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ),
            for (final ex in w.exercises)
              Padding(
                padding: const EdgeInsets.fromLTRB(Space.s48, 0, Space.s16, Space.s8),
                child: Text(_setsLine(ex), style: AppTheme.text.label),
              ),
          ],
        ),
      ),
    );
  }
}

int _levelFor(int streak) => StreakTier.forStreak(streak).index;
