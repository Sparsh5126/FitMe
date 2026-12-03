import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:fitme/core/models/user_profile.dart';
import 'package:fitme/features/dashboard/providers/user_provider.dart';
import 'package:fitme/features/nutrition/repositories/nutrition_repository.dart';
import 'package:fitme/features/consistency/models/consistency_models.dart';
import 'package:fitme/features/consistency/providers/consistency_provider.dart';
import 'package:fitme/features/streak/screens/streak_screen.dart' show FitMe3DModel;
import 'package:fitme/features/workout/repositories/workout_repository.dart';
import 'package:fitme/core/theme/app_theme.dart';
import 'package:fitme/core/widgets/grouped.dart';

final wrappedDataProvider = FutureProvider<WrappedData>((ref) async {
  final profile = ref.read(userProfileProvider).value;
  // Same streak source as Home and the Streak page, so the model matches.
  final snap = await ref.watch(consistencySnapshotProvider.future);
  return WrappedData.calculate(
    profile,
    currentStreak: snap.currentStreak,
    longestStreak: snap.longestStreak,
  );
});

class WrappedScreen extends ConsumerWidget {
  const WrappedScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final dataAsync = ref.watch(wrappedDataProvider);

    return Scaffold(
      backgroundColor: AppTheme.background,
      appBar: AppBar(title: const Text('FitMe Covered')),
      body: dataAsync.when(
        loading: () => Center(
          child: CircularProgressIndicator(color: AppTheme.textSecondary),
        ),
        error: (e, _) => Center(
          child: Padding(
            padding: const EdgeInsets.all(Space.s32),
            child: Text(
              '$e',
              textAlign: TextAlign.center,
              style: AppTheme.text.body.copyWith(color: AppTheme.error),
            ),
          ),
        ),
        data: (data) => _WrappedContent(data: data),
      ),
    );
  }
}

class _WrappedContent extends StatefulWidget {
  final WrappedData data;
  const _WrappedContent({required this.data});

  @override
  State<_WrappedContent> createState() => _WrappedContentState();
}

class _WrappedContentState extends State<_WrappedContent> {
  final _repaintKey = GlobalKey();
  bool _sharing = false;

  Future<void> _share() async {
    setState(() => _sharing = true);
    try {
      // Capture widget as image
      final boundary =
          _repaintKey.currentContext?.findRenderObject()
              as RenderRepaintBoundary?;
      if (boundary == null) return;
      final image = await boundary.toImage(pixelRatio: 3.0);
      final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
      if (byteData == null) return;
      final bytes = byteData.buffer.asUint8List();

      final tempDir = await getTemporaryDirectory();
      final file = await File('${tempDir.path}/fitme_covered.png').create();
      await file.writeAsBytes(bytes);

      await Share.shareXFiles([
        XFile(file.path),
      ], text: 'My year on FitMe, covered. #FitMeCovered');
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to share: $e'),
            backgroundColor: AppTheme.error,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _sharing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(),
      padding: EdgeInsets.only(
        top: Space.s8,
        bottom: MediaQuery.paddingOf(context).bottom + Space.s24,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ── Shareable card ───────────────────
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: Space.page),
            child: RepaintBoundary(
              key: _repaintKey,
              child: _WrappedCard(data: widget.data),
            ),
          ),

          const SizedBox(height: Space.s24),

          // ── Share button ─────────────────────
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: Space.page),
            child: PrimaryButton(
              label: 'Share My Covered',
              icon: Icons.ios_share_outlined,
              loading: _sharing,
              onPressed: _share,
            ),
          ),

          // ── Detailed stats ───────────────────
          _DetailedStats(data: widget.data),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────
// WRAPPED CARD (the shareable visual)
// ─────────────────────────────────────────────
class _WrappedCard extends StatelessWidget {
  final WrappedData data;
  const _WrappedCard({required this.data});

  @override
  Widget build(BuildContext context) {
    const tabular = [FontFeature.tabularFigures()];

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(Space.s24),
      decoration: BoxDecoration(
        color: AppTheme.surface,
        borderRadius: BorderRadius.circular(Radii.xl),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('FitMe', style: AppTheme.text.heading),
                    Text(
                      'Covered ${data.periodLabel}',
                      style: AppTheme.text.label,
                    ),
                  ],
                ),
              ),
              Icon(
                Icons.fitness_center_outlined,
                color: AppTheme.textSecondary,
                size: 28,
              ),
            ],
          ),

          const SizedBox(height: Space.s24),

          // Name
          Text(
            data.name,
            style: AppTheme.text.stat.copyWith(fontWeight: FontWeights.bold),
          ),
          const SizedBox(height: Space.s4),
          Text('Here\'s your journey', style: AppTheme.text.bodySecondary),

          const SizedBox(height: Space.s24),

          // Big stats
          Row(
            children: [
              _BigStat(
                value: '${formatCount(data.totalProtein)}g',
                label: 'Protein\nConsumed',
                color: AppTheme.proteinColor,
              ),
              _BigStat(
                value: formatCount(data.daysLogged),
                label: 'Days\nLogged',
                color: AppTheme.textPrimary,
              ),
              _BigStat(
                value: '${data.longestStreak}d',
                label: 'Longest\nStreak',
                color: AppTheme.textPrimary,
              ),
            ],
          ),

          const SizedBox(height: Space.s24),

          // Streak model: a still render of the 3D dumbbell, so it is
          // captured in the shared image exactly as it looks in the app.
          Center(
            child: Column(
              children: [
                SizedBox(
                  width: 240,
                  height: 120,
                  child: FitMe3DModel(
                    level: data.dumbbellLevel,
                    angleX: -0.2,
                    angleY: -0.4,
                    interactive: false,
                    autoRotate: false,
                    drawWireframe: false,
                  ),
                ),
                const SizedBox(height: Space.s4),
                Text(
                  data.dumbbellLabel,
                  style: AppTheme.text.label.copyWith(
                    fontWeight: FontWeights.semibold,
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: Space.s20),
          Container(height: 0.5, color: AppTheme.border),
          const SizedBox(height: Space.s16),

          // Secondary stats row
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              _SmallStat(formatCount(data.totalCalories), 'kcal total'),
              _SmallStat(formatCount(data.workoutsCompleted), 'workouts'),
              _SmallStat(formatCount(data.macroGoalHits), 'macro wins'),
            ],
          ),

          const SizedBox(height: Space.s20),

          // Footer
          Center(
            child: Text(
              'fitme.app',
              style: AppTheme.text.caption.copyWith(
                letterSpacing: 1,
                fontFeatures: tabular,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _BigStat extends StatelessWidget {
  final String value;
  final String label;
  final Color color;
  const _BigStat({
    required this.value,
    required this.label,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            value,
            style: AppTheme.text.heading.copyWith(
              color: AppTheme.readable(color),
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
          const SizedBox(height: Space.s4),
          Text(label, style: AppTheme.text.caption.copyWith(height: 1.3)),
        ],
      ),
    );
  }
}

class _SmallStat extends StatelessWidget {
  final String value;
  final String label;
  const _SmallStat(this.value, this.label);

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(
          value,
          style: AppTheme.text.subheading.copyWith(
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
        Text(label, style: AppTheme.text.caption),
      ],
    );
  }
}

// ─────────────────────────────────────────────
// DETAILED STATS (below card)
// ─────────────────────────────────────────────
class _DetailedStats extends StatelessWidget {
  final WrappedData data;
  const _DetailedStats({required this.data});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const GroupHeader('Full Breakdown'),
        InsetGroup(
          children: [
            _Row('Total Protein', '${formatCount(data.totalProtein)}g', AppTheme.proteinColor),
            _Row('Total Carbs', '${formatCount(data.totalCarbs)}g', AppTheme.carbsColor),
            _Row('Total Fats', '${formatCount(data.totalFats)}g', AppTheme.fatsColor),
            _Row(
              'Total Calories',
              '${formatCount(data.totalCalories)} kcal',
              AppTheme.caloriesColor,
            ),
          ],
        ),
        const SizedBox(height: Space.s24),
        InsetGroup(
          children: [
            _Row('Days Logged', formatCount(data.daysLogged), AppTheme.textSecondary),
            _Row(
              'Macro Goal Days Hit',
              formatCount(data.macroGoalHits),
              AppTheme.textSecondary,
            ),
            _Row(
              'Longest Streak',
              '${data.longestStreak} days',
              AppTheme.textSecondary,
            ),
            _Row('Efficiency', data.dumbbellLabel, AppTheme.textSecondary),
          ],
        ),
        const SizedBox(height: Space.s24),
        InsetGroup(
          children: [
            _Row(
              'Workouts Completed',
              formatCount(data.workoutsCompleted),
              AppTheme.textSecondary,
            ),
          ],
        ),
      ],
    );
  }
}

class _Row extends StatelessWidget {
  final String label;
  final String value;
  final Color color;
  const _Row(this.label, this.value, this.color);

  @override
  Widget build(BuildContext context) {
    return GroupRow(
      title: label,
      trailing: Text(
        value,
        style: AppTheme.text.body.copyWith(
          color: AppTheme.readable(color),
          fontWeight: FontWeights.semibold,
          fontFeatures: const [FontFeature.tabularFigures()],
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────
// WRAPPED DATA MODEL + CALCULATOR
// ─────────────────────────────────────────────
class WrappedData {
  final String name;
  final String periodLabel;
  final int totalProtein;
  final int totalCarbs;
  final int totalFats;
  final int totalCalories;
  final int daysLogged;
  final int macroGoalHits;
  final int longestStreak;
  final int workoutsCompleted;
  final int dumbbellLevel;
  final String dumbbellLabel;

  const WrappedData({
    required this.name,
    required this.periodLabel,
    required this.totalProtein,
    required this.totalCarbs,
    required this.totalFats,
    required this.totalCalories,
    required this.daysLogged,
    required this.macroGoalHits,
    required this.longestStreak,
    required this.workoutsCompleted,
    required this.dumbbellLevel,
    required this.dumbbellLabel,
  });

  static Future<WrappedData> calculate(
    UserProfile? profile, {
    int? currentStreak,
    int? longestStreak,
  }) async {
    if (profile == null) return _empty();

    final now = DateTime.now();
    final jan1 = DateTime(now.year);
    final logs = await NutritionRepository().getLogsForRange(jan1, now);
    final workouts =
        (await WorkoutRepository().getWorkoutsForRange(jan1, now)).length;

    int totalPro = 0, totalCarbs = 0, totalFats = 0, totalCals = 0;
    final proteinByDay = <String, int>{};
    for (final l in logs) {
      totalPro += l.protein;
      totalCarbs += l.carbs;
      totalFats += l.fats;
      totalCals += l.calories;
      proteinByDay[l.dateString] = (proteinByDay[l.dateString] ?? 0) + l.protein;
    }
    final daysLogged = proteinByDay.length;
    final proteinTarget = (profile.dynamicProtein * 0.85).round();
    final macroHits = proteinByDay.values.where((p) => p >= proteinTarget).length;

    final streak = currentStreak ?? profile.currentStreak;
    final longest = longestStreak ?? profile.longestStreak;

    final streakLevel = StreakTier.forStreak(streak);
    final level = streakLevel.index;

    return WrappedData(
      name: profile.name,
      periodLabel: '${DateTime.now().year}',
      totalProtein: totalPro,
      totalCarbs: totalCarbs,
      totalFats: totalFats,
      totalCalories: totalCals,
      daysLogged: daysLogged,
      macroGoalHits: macroHits,
      longestStreak: longest,
      workoutsCompleted: workouts,
      dumbbellLevel: level,
      dumbbellLabel: streakLevel.efficiencyLabel,
    );
  }

  static WrappedData _empty() => const WrappedData(
    name: '',
    periodLabel: '',
    totalProtein: 0,
    totalCarbs: 0,
    totalFats: 0,
    totalCalories: 0,
    daysLogged: 0,
    macroGoalHits: 0,
    longestStreak: 0,
    workoutsCompleted: 0,
    dumbbellLevel: 0,
    dumbbellLabel: 'Bronze Efficiency',
  );
}
