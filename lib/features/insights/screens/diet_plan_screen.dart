import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:fitme/core/theme/app_theme.dart';
import 'package:fitme/core/widgets/grouped.dart';
import 'package:fitme/core/ai/ai_key_screen.dart';
import 'package:fitme/core/ai/ai_key_service.dart';
import 'package:fitme/features/dashboard/providers/user_provider.dart';
import 'package:fitme/features/insights/services/diet_plan_service.dart';

class DietPlanNotifier extends Notifier<AsyncValue<List<DietMealPlan>?>> {
  @override
  AsyncValue<List<DietMealPlan>?> build() => const AsyncValue.data(null);

  Future<void> generate(
    String planType,
    String lifestyle,
    String budget,
  ) async {
    state = const AsyncValue.loading();
    try {
      final profile = ref.read(userProfileProvider).value;
      if (profile == null) throw Exception('Profile not loaded.');

      if (!AiKeyService.hasKey) {
        throw Exception('Add your AI key in Settings to use this.');
      }

      final plan = await DietPlanService.generatePlan(
        profile: profile,
        planType: planType,
        lifestyle: lifestyle,
        budget: budget,
      );

      if (plan == null || plan.isEmpty) {
        throw Exception('Failed to generate plan. Please try again.');
      }

      state = AsyncValue.data(plan);

    } catch (e, st) {
      state = AsyncValue.error(e, st);
    }
  }

  void reset() => state = const AsyncValue.data(null);
}

final dietPlanProvider =
    NotifierProvider<DietPlanNotifier, AsyncValue<List<DietMealPlan>?>>(
      DietPlanNotifier.new,
    );

class DietPlanScreen extends ConsumerStatefulWidget {
  const DietPlanScreen({super.key});

  @override
  ConsumerState<DietPlanScreen> createState() => _DietPlanScreenState();
}

class _DietPlanScreenState extends ConsumerState<DietPlanScreen> {
  String _selectedType = 'Vegetarian';
  String _selectedLifestyle = 'Student';
  String _selectedBudget = 'Medium';

  final List<String> _types = [
    'Vegetarian',
    'Non Vegetarian',
    'Keto',
    'High Protein',
    'Fat Loss',
    'Lean Bulk',
  ];
  final List<String> _lifestyles = [
    'Student',
    'Working professional',
    'Business owner',
  ];
  final List<String> _budgets = ['Low', 'Medium', 'High'];

  @override
  Widget build(BuildContext context) {
    final hasKey = ref.watch(hasAiKeyProvider);
    final planState = ref.watch(dietPlanProvider);

    return Scaffold(
      backgroundColor: AppTheme.background,
      appBar: AppBar(
        title: const Text('Smart Diet Planner'),
        actions: [
          if (planState.value != null)
            IconButton(
              icon: const Icon(Icons.refresh_rounded),
              tooltip: 'Start over',
              onPressed: () => ref.read(dietPlanProvider.notifier).reset(),
            ),
        ],
      ),
      body: !hasKey
          ? const AiKeyRequiredView(feature: 'Smart Diet Planner')
          : planState.when(
              loading: () => const _LoadingView(),
              error: (e, _) => _ErrorView(error: e.toString()),
              data: (plan) {
                if (plan == null) return _buildConfigurationForm();
                return _buildGeneratedPlan(plan);
              },
            ),
    );
  }

  EdgeInsets get _listPadding => EdgeInsets.only(
    top: Space.s8,
    bottom: MediaQuery.paddingOf(context).bottom + Space.s24,
  );

  Widget _chips(
    List<String> options,
    String selected,
    ValueChanged<String> onSelect,
  ) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: Space.page),
      child: Wrap(
        spacing: Space.s8,
        runSpacing: Space.s8,
        children: options
            .map(
              (o) => _ChoiceChip(
                label: o,
                isSelected: selected == o,
                onTap: () => onSelect(o),
              ),
            )
            .toList(),
      ),
    );
  }

  Widget _buildConfigurationForm() {
    return ListView(
      padding: _listPadding,
      physics: const BouncingScrollPhysics(),
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: Space.page + Space.s4),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Design Your Plan', style: AppTheme.text.heading),
              const SizedBox(height: Space.s8),
              Text(
                'Customize your AI-generated meal plan based on your preferences, schedule, and budget.',
                style: AppTheme.text.bodySecondary,
              ),
            ],
          ),
        ),

        const GroupHeader('Plan Type'),
        _chips(_types, _selectedType, (t) => setState(() => _selectedType = t)),

        const GroupHeader('Lifestyle / Schedule'),
        _chips(
          _lifestyles,
          _selectedLifestyle,
          (l) => setState(() => _selectedLifestyle = l),
        ),

        const GroupHeader('Budget'),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: Space.page),
          child: _SegmentedControl(
            options: _budgets,
            selected: _selectedBudget,
            onChanged: (b) => setState(() => _selectedBudget = b),
          ),
        ),
        const SizedBox(height: Space.s40),

        Padding(
          padding: const EdgeInsets.symmetric(horizontal: Space.page),
          child: PrimaryButton(
            label: 'Generate My Plan',
            icon: Icons.auto_awesome_outlined,
            onPressed: () => ref
                .read(dietPlanProvider.notifier)
                .generate(_selectedType, _selectedLifestyle, _selectedBudget),
          ),
        ),
      ],
    );
  }

  Widget _buildGeneratedPlan(List<DietMealPlan> plan) {
    int totalCals = plan.fold(0, (sum, m) => sum + m.calories);
    int totalPro = plan.fold(0, (sum, m) => sum + m.protein);

    return ListView(
      padding: _listPadding,
      physics: const BouncingScrollPhysics(),
      children: [
        InsetGroup(
          children: [
            Padding(
              padding: const EdgeInsets.all(Space.s16),
              child: Column(
                children: [
                  Text('Target Met!', style: AppTheme.text.subheading),
                  const SizedBox(height: Space.s12),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: [
                      _MacroStat(formatCount(totalCals), 'kcal'),
                      _MacroStat('${totalPro}g', 'Protein'),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
        const GroupHeader('Meals'),
        InsetGroup(
          children: [for (final meal in plan) _MealPlanRow(meal: meal)],
        ),
      ],
    );
  }
}

/// Neutral chip: surface when idle, ink fill when selected.
class _ChoiceChip extends StatelessWidget {
  final String label;
  final bool isSelected;
  final VoidCallback onTap;

  const _ChoiceChip({
    required this.label,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(
          horizontal: Space.s16,
          vertical: Space.s8,
        ),
        decoration: BoxDecoration(
          color: isSelected ? AppTheme.textPrimary : AppTheme.surface,
          borderRadius: BorderRadius.circular(Radii.pill),
        ),
        child: Text(
          label,
          style: AppTheme.text.label.copyWith(
            color: isSelected ? AppTheme.background : AppTheme.textPrimary,
            fontWeight: isSelected ? FontWeights.semibold : FontWeights.medium,
          ),
        ),
      ),
    );
  }
}

/// Neutral segmented control (gray track, raised thumb, ink text).
class _SegmentedControl extends StatelessWidget {
  final List<String> options;
  final String selected;
  final ValueChanged<String> onChanged;

  const _SegmentedControl({
    required this.options,
    required this.selected,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(Space.s2),
      decoration: BoxDecoration(
        color: AppTheme.surfaceSecondary,
        borderRadius: BorderRadius.circular(Radii.sm + Space.s2),
      ),
      child: Row(
        children: options.map((o) {
          final isSelected = selected == o;
          return Expanded(
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () => onChanged(o),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                padding: const EdgeInsets.symmetric(vertical: Space.s8),
                alignment: Alignment.center,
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
                child: Text(
                  o,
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

class _MealPlanRow extends StatelessWidget {
  final DietMealPlan meal;
  const _MealPlanRow({required this.meal});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(Space.s16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  meal.mealName,
                  style: AppTheme.text.body.copyWith(
                    fontWeight: FontWeights.semibold,
                  ),
                ),
              ),
              const SizedBox(width: Space.s8),
              Text(meal.time, style: AppTheme.text.label),
            ],
          ),
          const SizedBox(height: Space.s8),
          Text(
            meal.foodDescription,
            style: AppTheme.text.bodySecondary.copyWith(height: 1.4),
          ),
          const SizedBox(height: Space.s12),
          Wrap(
            spacing: Space.s16,
            runSpacing: Space.s4,
            children: [
              _MacroBadge(formatCount(meal.calories), 'kcal', AppTheme.caloriesColor),
              _MacroBadge('${meal.protein}g', 'Pro', AppTheme.proteinColor),
              _MacroBadge('${meal.carbs}g', 'Carb', AppTheme.carbsColor),
              _MacroBadge('${meal.fats}g', 'Fat', AppTheme.fatsColor),
            ],
          ),
        ],
      ),
    );
  }
}

/// Small inline macro: colored value, gray label. No fill.
class _MacroBadge extends StatelessWidget {
  final String val, label;
  final Color color;
  const _MacroBadge(this.val, this.label, this.color);
  @override
  Widget build(BuildContext context) => Text.rich(
    TextSpan(
      children: [
        TextSpan(
          text: val,
          style: TextStyle(color: AppTheme.readable(color), fontWeight: FontWeights.semibold),
        ),
        TextSpan(text: ' $label'),
      ],
    ),
    style: AppTheme.text.label.copyWith(
      fontFeatures: const [FontFeature.tabularFigures()],
    ),
  );
}

class _MacroStat extends StatelessWidget {
  final String val, label;
  const _MacroStat(this.val, this.label);
  @override
  Widget build(BuildContext context) => Column(
    children: [
      Text(
        val,
        style: AppTheme.text.heading.copyWith(
          fontFeatures: const [FontFeature.tabularFigures()],
        ),
      ),
      Text(label, style: AppTheme.text.label),
    ],
  );
}

class _LoadingView extends StatelessWidget {
  const _LoadingView();
  @override
  Widget build(BuildContext context) => Center(
    child: Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        CircularProgressIndicator(color: AppTheme.info),
        const SizedBox(height: Space.s24),
        Text(
          'Crafting your perfect diet...',
          style: AppTheme.text.body.copyWith(fontWeight: FontWeights.semibold),
        ),
        const SizedBox(height: Space.s8),
        Text(
          'Crunching macros and matching your budget.',
          style: AppTheme.text.bodySecondary,
        ),
      ],
    ),
  );
}

class _ErrorView extends ConsumerWidget {
  final String error;
  const _ErrorView({required this.error});
  @override
  Widget build(BuildContext context, WidgetRef ref) => Center(
    child: Padding(
      padding: const EdgeInsets.all(Space.s32),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.error_outline_rounded, color: AppTheme.error, size: 48),
          const SizedBox(height: Space.s16),
          Text(
            error,
            textAlign: TextAlign.center,
            style: AppTheme.text.body.copyWith(color: AppTheme.error),
          ),
          const SizedBox(height: Space.s24),
          TextButton(
            onPressed: () => ref.read(dietPlanProvider.notifier).reset(),
            style: TextButton.styleFrom(
              foregroundColor: AppTheme.isLight
                  ? AppTheme.accentDark
                  : AppTheme.accent,
              textStyle: AppTheme.text.body.copyWith(
                fontWeight: FontWeights.semibold,
              ),
            ),
            child: const Text('Try Again'),
          ),
        ],
      ),
    ),
  );
}
