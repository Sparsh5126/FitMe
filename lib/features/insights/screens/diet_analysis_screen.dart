import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:fitme/core/theme/app_theme.dart';
import 'package:fitme/core/widgets/grouped.dart';
import 'package:fitme/core/ai/ai_key_screen.dart';
import 'package:fitme/core/ai/ai_key_service.dart';
import 'package:fitme/features/dashboard/providers/user_provider.dart';
import 'package:fitme/features/nutrition/models/food_item.dart';
import 'package:fitme/features/nutrition/repositories/nutrition_repository.dart';
import 'package:fitme/features/insights/services/diet_analysis_service.dart';

// ─────────────────────────────────────────────
// AI features require the user's own key (see AiKeyService).
// ─────────────────────────────────────────────

// ─────────────────────────────────────────────
// AI DIET ANALYSIS NOTIFIER
// ─────────────────────────────────────────────
class AiAnalysisNotifier extends Notifier<AsyncValue<DietAnalysisResult?>> {
  @override
  AsyncValue<DietAnalysisResult?> build() => const AsyncValue.data(null);

  Future<void> generate() async {
    state = const AsyncValue.loading();
    try {
      final profile = ref.read(userProfileProvider).value;
      if (profile == null) {
        throw Exception('User profile not found. Please complete profile.');
      }

      if (!AiKeyService.hasKey) {
        throw Exception('Add your AI key in Settings to use this.');
      }

      final repo = NutritionRepository();
      final now = DateTime.now();
      final List<FoodItem> allLogs = [];

      for (int i = 0; i < 7; i++) {
        final dateStr = FoodItem.dateFor(now.subtract(Duration(days: i)));
        final logs = await repo.getLogsForDate(dateStr);
        allLogs.addAll(logs);
      }

      if (allLogs.isEmpty) {
        throw Exception(
          'No food logged in the last 7 days. Start logging to get insights!',
        );
      }

      final result = await DietAnalysisService.analyze7Days(allLogs, profile);
      if (result == null) {
        throw Exception('AI could not generate insights at this time.');
      }

      state = AsyncValue.data(result);

    } catch (e, st) {
      state = AsyncValue.error(e, st);
    }
  }
}

final aiAnalysisProvider =
    NotifierProvider<AiAnalysisNotifier, AsyncValue<DietAnalysisResult?>>(
      AiAnalysisNotifier.new,
    );

// ─────────────────────────────────────────────
// UI SCREEN
// ─────────────────────────────────────────────
class DietAnalysisScreen extends ConsumerWidget {
  const DietAnalysisScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final hasKey = ref.watch(hasAiKeyProvider);
    final analysisState = ref.watch(aiAnalysisProvider);
    void generate() => ref.read(aiAnalysisProvider.notifier).generate();

    return Scaffold(
      backgroundColor: AppTheme.background,
      appBar: AppBar(title: const Text('Analyse Diet')),
      body: !hasKey
          ? const AiKeyRequiredView(feature: 'Diet analysis')
          : ListView(
              padding: EdgeInsets.only(
                top: Space.s8,
                bottom: MediaQuery.paddingOf(context).bottom + Space.s24,
              ),
              physics: const BouncingScrollPhysics(),
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: Space.page + Space.s4,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(
                            Icons.auto_awesome_outlined,
                            color: AppTheme.info,
                            size: 22,
                          ),
                          const SizedBox(width: Space.s8),
                          Text('7-Day AI Review', style: AppTheme.text.heading),
                        ],
                      ),
                      const SizedBox(height: Space.s8),
                      Text(
                        'Gemini will analyze your exact logs over the last 7 days against your personal diet goals to find patterns, missing nutrients, and performance gaps.',
                        style: AppTheme.text.bodySecondary.copyWith(height: 1.5),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: Space.s24),

                if (analysisState is AsyncLoading)
                  InsetGroup(
                    children: [
                      Padding(
                        padding: const EdgeInsets.all(Space.s32),
                        child: Column(
                          children: [
                            CircularProgressIndicator(color: AppTheme.info),
                            const SizedBox(height: Space.s20),
                            Text(
                              'Analyzing 7-day logs...',
                              style: AppTheme.text.bodySecondary.copyWith(
                                fontWeight: FontWeights.semibold,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  )
                else if (analysisState is AsyncError)
                  InsetGroup(
                    children: [
                      Padding(
                        padding: const EdgeInsets.all(Space.s16),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Icon(
                              Icons.error_outline_rounded,
                              color: AppTheme.error,
                              size: 20,
                            ),
                            const SizedBox(width: Space.s12),
                            Expanded(
                              child: Text(
                                '${analysisState.error}',
                                style: AppTheme.text.body.copyWith(
                                  color: AppTheme.error,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  )
                else if (analysisState.value == null)
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: Space.page),
                    child: PrimaryButton(
                      label: 'Generate 7-Day Analysis',
                      icon: Icons.analytics_outlined,
                      onPressed: generate,
                    ),
                  )
                else ...[
                  _InsightSection(
                    icon: Icons.fitness_center_rounded,
                    title: 'Protein Gaps',
                    text: analysisState.value!.proteinGaps,
                    color: AppTheme.proteinColor,
                  ),
                  _InsightSection(
                    icon: Icons.local_fire_department_outlined,
                    title: 'Calorie Trends',
                    text: analysisState.value!.calorieTrends,
                    color: AppTheme.caloriesColor,
                  ),
                  _InsightSection(
                    icon: Icons.schedule_outlined,
                    title: 'Meal Timing',
                    text: analysisState.value!.mealTiming,
                    color: AppTheme.info,
                  ),
                  _InsightSection(
                    icon: Icons.fastfood_outlined,
                    title: 'Junk Frequency',
                    text: analysisState.value!.junkFrequency,
                    color: AppTheme.error,
                  ),
                  _InsightSection(
                    icon: Icons.health_and_safety_outlined,
                    title: 'Micronutrient Warnings',
                    text: analysisState.value!.micronutrientWarnings,
                    color: AppTheme.success,
                  ),
                  const SizedBox(height: Space.s24),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: Space.page),
                    child: PrimaryButton(
                      label: 'Recalculate Analysis',
                      icon: Icons.refresh_rounded,
                      onPressed: generate,
                    ),
                  ),
                ],
              ],
            ),
    );
  }
}

/// One result section: a small header and the AI text in an inset group.
class _InsightSection extends StatelessWidget {
  final IconData icon;
  final String title;
  final String text;
  final Color color;

  const _InsightSection({
    required this.icon,
    required this.title,
    required this.text,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        GroupHeader(title),
        InsetGroup(
          children: [
            Padding(
              padding: const EdgeInsets.all(Space.s16),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(icon, color: color, size: 20),
                  const SizedBox(width: Space.s12),
                  Expanded(
                    child: Text(
                      text,
                      style: AppTheme.text.body.copyWith(height: 1.5),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ],
    );
  }
}
